package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
)

// define constants
const maxRedisListSize = 100

// define metric stucts
type TimeValuePair struct {
	Timestamp int64   `json:"timestamp"`
	Value     float64 `json:"value"`
}

type MetricBatch struct {
	Hostname string          `json:"hostname"`
	CPU      []TimeValuePair `json:"cpu"`
	Memory   []TimeValuePair `json:"memory"`
	SentAt   int64           `json:"sent_at"`
}

// define global variables
var ctx = context.Background()
var rdb *redis.Client

func main() {
	// datastore initializtion
	initDataStore()

	// router
	router := gin.Default()
	router.Use(cors.Default())

	// endpoints for dashboard
	router.GET("/dashboard/hosts", getHosts)
	router.GET("/dashboard/cpu", getCpuUtil)
	router.GET("/dashboard/memory", getMemoryUtil)

	// endspoints for collector
	router.POST("/collector", collectMetric)

	// endpoint for health check
	router.GET("/health", func(c *gin.Context) {
		c.String(http.StatusOK, "OK")
	})
	// router.Run("<ip_addr>:8080")
	router.Run(":8080")
}

func getHosts(c *gin.Context) {
	keys, err := rdb.Keys(ctx, "*:cpu").Result()
	if err != nil {
		log.Printf("Failed to get hosts from Redis: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	hosts := make([]string, 0, len(keys))
	for _, k := range keys {
		host := k[:len(k)-len(":cpu")] // remove postfix ":cpu" to get hostname
		hosts = append(hosts, host)
	}

	c.JSON(http.StatusOK, gin.H{"hosts": hosts})

}

// GET /dashboard/cpu?h=...&l=...
func getCpuUtil(c *gin.Context) {
	log.Println("GET /dashboard/cpu", "host:", c.Query("h"))
	getMetrics(c, "cpu", "50")
}

// GET /dashboard/memory?h=...&l=...
func getMemoryUtil(c *gin.Context) {
	log.Println("GET /dashboard/memory", "host:", c.Query("h"))
	getMetrics(c, "mem", "50")
}

func getMetrics(c *gin.Context, metric string, defaultLimit string) {
	host := c.Query("h")
	if host == "" {
		log.Printf("Missing host parameter to get %s data", metric)
		c.JSON(http.StatusBadRequest, gin.H{"error": "Missing host parameter"})
		return
	}

	limitStr := c.DefaultQuery("l", defaultLimit)
	limit, err := strconv.Atoi(limitStr)
	if err != nil || limit <= 0 {
		limit, err = strconv.Atoi(defaultLimit)
		if err != nil || limit <= 0 {
			limit = 50
		}
	}

	key := fmt.Sprintf("%s:%s", host, metric)

	values, err := rdb.LRange(ctx, key, 0, int64(limit-1)).Result()
	if err != nil {
		log.Printf("Failed to get %s data for host %s: %v", metric, host, err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	var metrics []TimeValuePair
	for i := len(values) - 1; i >= 0; i-- {
		var tvp TimeValuePair
		if err := json.Unmarshal([]byte(values[i]), &tvp); err == nil {
			metrics = append(metrics, tvp)
		}
	}

	fieldName := fmt.Sprintf("%s_data", metric)
	c.JSON(http.StatusOK, gin.H{
		"host":    host,
		fieldName: metrics,
	})
}

// POST /collector
func collectMetric(c *gin.Context) {
	// convert request body to MetricBatch
	var batch MetricBatch
	if err := c.ShouldBindJSON(&batch); err != nil {
		log.Printf("Cannot parse request body into MetricBatch variable: %v", err)
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()}) // status 400 + error
		return
	}

	// prepare Redis keys
	keyCpu := fmt.Sprintf("%s:cpu", batch.Hostname)
	keyMem := fmt.Sprintf("%s:mem", batch.Hostname)

	// marshal CPU and memory data
	cpuData, err := marshalMetricsBatch(batch.CPU)
	if err != nil {
		log.Printf("Failed to marshal CPU batch: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	memData, err := marshalMetricsBatch(batch.Memory)
	if err != nil {
		log.Printf("Failed to marshal Memory batch: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// use TxPipeline to batch store CPU and Memory data in Redis and trim lists to maintain fixed length (FIFO)
	pipe := rdb.TxPipeline()

	// push CPU data
	for _, ele := range cpuData {
		pipe.LPush(ctx, keyCpu, ele)
	}
	pipe.LTrim(ctx, keyCpu, 0, maxRedisListSize-1) // keep list within max size
	pipe.Expire(ctx, keyCpu, 24*time.Hour)         // clean data after 24 hr

	// push Memory data
	for _, ele := range memData {
		pipe.LPush(ctx, keyMem, ele)
	}
	pipe.LTrim(ctx, keyMem, 0, maxRedisListSize-1)
	pipe.Expire(ctx, keyMem, 24*time.Hour)

	// execute pipeline
	_, err = pipe.Exec(ctx)
	if err != nil {
		log.Printf("Failed to write batch metrics to Redis: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "ok"}) // status 200
}

// helper function: marshal CPU and memory metrics
func marshalMetricsBatch(pairs []TimeValuePair) ([][]byte, error) {
	result := make([][]byte, 0, len(pairs))
	for _, ele := range pairs {
		data, err := json.Marshal(ele)
		if err != nil {
			return nil, err
		}
		result = append(result, data)
	}
	return result, nil
}

// helper function: initialize Redis datastore
func initDataStore() {
	rdb = redis.NewClient(&redis.Options{
		Addr: "localhost:6379", // Redis server address
		// Addr:     "redis:6379", // Redis server address
		Password: "", // No password set
		DB:       0,  // Use default DB
	})
}
