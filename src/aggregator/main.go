package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/service/sqs"
	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
)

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

// define configuration variables
var queueURL string
var redisEndpoint string
var redisPort string
var numWorkers int
var defaultGetMetricLimit int
var redisMode string

// define global variables
var ctx = context.Background()
var rdb redis.UniversalClient
var sqsClient *sqs.Client

func main() {
	// init
	getEnvVar()
	initDataStore()
	initSQS()

	// start SQS polling using multi workers (worker number defined by configuration)
	for i := 0; i < numWorkers; i++ {
		go pollSQS()
	}

	// router
	router := gin.Default()
	router.Use(cors.Default())

	// endpoints for dashboard
	router.GET("/dashboard/hosts", getHosts)
	router.GET("/dashboard/cpu", getCpuUtil)
	router.GET("/dashboard/memory", getMemoryUtil)
	router.GET("/dashboard/cpu/range", getCpuUtilTimeRange)
	router.GET("/dashboard/memory/range", getMemoryUtilTimeRange)

	// endpoint for health check
	router.GET("/health", func(c *gin.Context) {
		c.String(http.StatusOK, "OK")
	})

	// router.Run("<ip_addr>:8080")
	router.Run(":8080")
}

// GET /dashboard/hosts
func getHosts(c *gin.Context) {
	var keys []string
	var err error

	if redisMode == "cluster" {
		// Cluster mode: traverse all nodes
		keySet := make(map[string]struct{})
		err = rdb.(*redis.ClusterClient).ForEachMaster(ctx, func(ctx context.Context, client *redis.Client) error {
			nodeKeys, err := client.Keys(ctx, "*:cpu").Result()
			if err != nil {
				return err
			}
			for _, k := range nodeKeys {
				keySet[k] = struct{}{}
			}
			return nil
		})
		for k := range keySet {
			keys = append(keys, k)
		}
	} else {
		// Single mode
		keys, err = rdb.Keys(ctx, "*:cpu").Result()
	}

	if err != nil {
		log.Printf("Failed to get hosts from Redis: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	hosts := make([]string, 0, len(keys)) // remove postfix ":cpu" to get hostname
	for _, k := range keys {
		host := k[:len(k)-len(":cpu")]
		hosts = append(hosts, host)
	}

	c.JSON(http.StatusOK, gin.H{"hosts": hosts})
}

// GET /dashboard/cpu?h=...&l=...
func getCpuUtil(c *gin.Context) {
	log.Println("GET /dashboard/cpu", "host:", c.Query("h"))
	getMetrics(c, "cpu", defaultGetMetricLimit)
}

// GET /dashboard/memory?h=...&l=...
func getMemoryUtil(c *gin.Context) {
	log.Println("GET /dashboard/memory", "host:", c.Query("h"))
	getMetrics(c, "mem", defaultGetMetricLimit)
}

func getMetrics(c *gin.Context, metric string, defaultLimit int) {
	host := c.Query("h")
	if host == "" {
		log.Printf("Missing host parameter to get %s data", metric)
		c.JSON(http.StatusBadRequest, gin.H{"error": "Missing host parameter"})
		return
	}

	limitStr := c.DefaultQuery("l", "-1")
	limit, err := strconv.Atoi(limitStr)
	if err != nil || limit <= 0 {
		limit = defaultLimit
	}

	key := fmt.Sprintf("%s:%s", host, metric)

	// get the latest N data (in descending order of score)
	values, err := rdb.ZRevRange(ctx, key, 0, int64(limit-1)).Result()
	if err != nil {
		log.Printf("Failed to get %s data for host %s: %v", metric, host, err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	var metrics []TimeValuePair
	// Reverse the sequence (latest first)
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

// GET /dashboard/cpu/range?h=...&start=...&end=...
func getCpuUtilTimeRange(c *gin.Context) {
	log.Println("GET /dashboard/cpu", "host:", c.Query("h"), "start:", c.Query("start"), "end:", c.Query("end"))
	getMetricsTimeRange(c, "cpu")
}

// GET /dashboard/memory/range?h=...&start=...&end=...
func getMemoryUtilTimeRange(c *gin.Context) {
	log.Println("GET /dashboard/memory", "host:", c.Query("h"), "start:", c.Query("start"), "end:", c.Query("end"))
	getMetricsTimeRange(c, "mem")
}

func getMetricsTimeRange(c *gin.Context, metric string) {
	host := c.Query("h")
	startStr := c.Query("start") // Unix timestamp
	endStr := c.Query("end")     // Unix timestamp

	// check parameters
	if host == "" {
		log.Printf("Missing host parameter to get %s data", metric)
		c.JSON(http.StatusBadRequest, gin.H{"error": "Missing host parameter"})
		return
	}
	_, err := strconv.ParseInt(startStr, 10, 64)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid start timestamp"})
		return
	}
	_, err = strconv.ParseInt(endStr, 10, 64)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid end timestamp"})
		return
	}

	// get data from Redis ZSet by time range
	key := fmt.Sprintf("%s:%s", host, metric)
	values, err := rdb.ZRangeByScore(ctx, key, &redis.ZRangeBy{
		Min: startStr,
		Max: endStr,
	}).Result()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// unmarshal into go struct
	var metrics []TimeValuePair
	for _, v := range values {
		var tvp TimeValuePair
		if err := json.Unmarshal([]byte(v), &tvp); err == nil {
			metrics = append(metrics, tvp)
		}
	}

	c.JSON(http.StatusOK, gin.H{
		"host":    host,
		"metrics": metrics,
	})
}

// function: assign configruation variables from environement variables
func getEnvVar() {
	configuredGetMetricLim, err := strconv.Atoi(os.Getenv("AGGREGATOR_GET_METRIC_LIMIT"))
	if err == nil && configuredGetMetricLim >= 1 {
		defaultGetMetricLimit = configuredGetMetricLim
	} else {
		defaultGetMetricLimit = 50 // default
	}
	configuredWorkerNum, err := strconv.Atoi(os.Getenv("AGGREGATOR_WORKERS_PER_INSTANCE"))
	if err == nil && configuredWorkerNum >= 1 {
		numWorkers = configuredWorkerNum
	} else {
		numWorkers = 3 // default
	}
	redisEndpoint = os.Getenv("REDIS_CLUSTER_ENDPOINT")
	redisPort = os.Getenv("REDIS_CLUSTER_PORT")
	redisMode = os.Getenv("REDIS_MODE") // "cluster" or "single"

	if redisMode != "cluster" && redisMode != "single" {
		redisMode = "single"
	}
	if redisEndpoint == "" || redisPort == "" {
		log.Fatalf("failed to get environment variables: REDIS_CLUSTER_ENDPOINT or REDIS_CLUSTER_PORT")
	}

	queueURL = os.Getenv("METRIC_SQS_URL")
	if queueURL == "" {
		log.Fatalf("failed to get environment variable: METRIC_SQS_URL")
	}
}

// function: initialize Redis datastore
func initDataStore() {
	if redisMode == "cluster" {
		rdb = redis.NewClusterClient(&redis.ClusterOptions{
			Addrs: []string{
				fmt.Sprintf("%s:%s", redisEndpoint, redisPort),
			},
		})
		log.Println("Using Redis Cluster mode")
	} else {
		rdb = redis.NewClient(&redis.Options{
			Addr: fmt.Sprintf("%s:%s", redisEndpoint, redisPort),
		})
		log.Println("Using Redis Single mode")
	}
}

// function: initialize SQS client
func initSQS() {
	cfg, err := config.LoadDefaultConfig(ctx)
	if err != nil {
		log.Fatalf("failed to load AWS config: %v", err)
	}

	sqsClient = sqs.NewFromConfig(cfg)
}

// function: pull SQS
func pollSQS() {
	for {
		output, err := sqsClient.ReceiveMessage(ctx, &sqs.ReceiveMessageInput{
			QueueUrl:            &queueURL,
			MaxNumberOfMessages: 10, // Max messages to receive in one call (1-10)
			WaitTimeSeconds:     20, // Enable long polling (20 seconds)
			VisibilityTimeout:   30, // Time messages are invisible after being received
		})
		if err != nil {
			log.Printf("Error receiving SQS message %v", err)
			continue
		}

		for _, msg := range output.Messages {
			// parse message
			var batch MetricBatch
			if err := json.Unmarshal([]byte(*msg.Body), &batch); err != nil {
				log.Printf("Failed to parse SQS message: %v", err)
				continue
			}

			// store metrics to Redis Cluster
			if err := saveMetricBatch(batch); err != nil {
				log.Printf("Failed to save metrics: %v", err)
				continue
			}

			// delete the message after processing
			sqsClient.DeleteMessage(ctx, &sqs.DeleteMessageInput{
				QueueUrl:      &queueURL,
				ReceiptHandle: msg.ReceiptHandle,
			})
		}
	}
}

// function: save MetricBatch to datastore
func saveMetricBatch(batch MetricBatch) error {
	// prepare Redis keys
	keyCpu := fmt.Sprintf("%s:cpu", batch.Hostname)
	keyMem := fmt.Sprintf("%s:mem", batch.Hostname)

	// marshal CPU and memory data
	cpuData, err := marshalMetricsBatch(batch.CPU)
	if err != nil {
		return err
	}
	memData, err := marshalMetricsBatch(batch.Memory)
	if err != nil {
		return err
	}

	// use TxPipeline to batch store CPU and Memory data in Redis Sorted Set
	pipe := rdb.TxPipeline()

	// push CPU data
	pipe.ZAdd(ctx, keyCpu, cpuData...)
	pipe.Expire(ctx, keyCpu, 12*time.Hour)

	// push Memory data
	pipe.ZAdd(ctx, keyMem, memData...)
	pipe.Expire(ctx, keyMem, 12*time.Hour)

	// execute pipeline
	_, err = pipe.Exec(ctx)
	return err
}

// helper function: marshal CPU and memory metrics
func marshalMetricsBatch(pairs []TimeValuePair) ([]redis.Z, error) {
	result := make([]redis.Z, 0, len(pairs))
	for _, tvp := range pairs {
		data, err := json.Marshal(tvp)
		if err != nil {
			return nil, err
		}
		result = append(result, redis.Z{
			Score:  float64(tvp.Timestamp),
			Member: data,
		})
	}
	return result, nil
}
