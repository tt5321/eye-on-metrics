package main

import (
	"context"
	"encoding/json"
	"log"
	"os"
	"strconv"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/service/sqs"
	"github.com/joho/godotenv"
	"github.com/shirou/gopsutil/v3/cpu"
	"github.com/shirou/gopsutil/v3/mem"
)

// define constant
const maxSliceSize = 100
const maxRetries = 3

// define structs
type MetricBatch struct {
	Hostname string          `json:"hostname"`
	CPU      []TimeValuePair `json:"cpu"`
	Memory   []TimeValuePair `json:"memory"`
	SentAt   int64           `json:"sent_at"`
}

type TimeValuePair struct {
	Timestamp int64   `json:"timestamp"`
	Value     float64 `json:"value"`
}

// define global variables
var sqsClient *sqs.Client
var queueURL string
var ctx = context.Background()
var interval time.Duration
var batchSize int

func main() {
	// initialize
	hostname, _ := os.Hostname()
	initConfig()

	// define slices to store metrics - [{timestamp:metricValue}, {...}, ...]
	var cpuData []TimeValuePair
	var memData []TimeValuePair

	// collect metrics every interval seconds
	ticker := time.NewTicker(interval)
	defer ticker.Stop()

	for {
		<-ticker.C
		// collect metrics
		if max(len(cpuData), len(memData)) >= maxSliceSize { // use bulkhead to prevent the slice from growing indefinitely
			log.Println("Warning: Buffer full, skip collecting new metrics to prevent overload.")
			// time.Sleep(time.Second)
		} else {
			// get CPU utilization stat
			cpuUtilData, errCPU := getCpuUtil()
			if errCPU == nil {
				cpuData = append(cpuData, TimeValuePair{time.Now().UnixMilli(), cpuUtilData})
			}
			// get memory utilization stat
			memUtilData, errMem := getMemUtil()
			if errMem == nil {
				memData = append(memData, TimeValuePair{time.Now().UnixMilli(), memUtilData})
			}
		}

		// aggregate and send data in batch
		if min(len(cpuData), len(memData)) >= batchSize {
			batch := MetricBatch{
				Hostname: hostname,
				CPU:      cpuData,
				Memory:   memData,
				SentAt:   time.Now().UnixMilli(),
			}

			body, err := json.Marshal(batch)
			if err != nil {
				log.Println("Cannot convert MetricBatch variable to JSON format:", err)
				continue
			}

			// POST to aggregator (retry if failed until maximum retry limit is reached)
			success := false
			for attempt := 1; attempt <= maxRetries; attempt++ {
				_, err := sqsClient.SendMessage(ctx, &sqs.SendMessageInput{
					QueueUrl:    &queueURL,
					MessageBody: aws.String(string(body)),
				})
				if err != nil {
					log.Printf("Attempt %d: Send metric to aggregator API Gateway failed: %v\n", attempt, err)
					time.Sleep(200 * time.Millisecond) // retry after 200 ms
					continue
				}
				success = true
				log.Println("Sent metric to aggregator API Gateway succeeded.")
				break
			}
			if !success {
				log.Println("Failed to send metric after retries, skipping this batch.")
				continue
			}

			// clear slices if batch sent
			cpuData = []TimeValuePair{}
			memData = []TimeValuePair{}
		}
	}
}

func initConfig() {
	_ = godotenv.Load() // for load from .env

	// get SQS configuration
	queueURL = os.Getenv("SQS_QUEUE_URL")
	if queueURL == "" {
		log.Fatal("failed to get environment variable: SQS_QUEUE_URL")
	}

	cfg, err := config.LoadDefaultConfig(ctx)
	if err != nil {
		log.Fatalf("failed to load AWS config: %v", err)
	}
	sqsClient = sqs.NewFromConfig(cfg)

	// get interval configuration
	intervalStr := os.Getenv("COLLECT_INTERVAL")
	intervalSec, err := strconv.ParseFloat(intervalStr, 64)
	if err != nil || intervalSec < 0 {
		log.Printf("Cannot convert interval input to float format: %v, using default 0\n", err)
		intervalSec = 1 // default time
	}
	interval = time.Duration(intervalSec) * time.Second

	// get batch size
	batchSizeStr := os.Getenv("BATCH_SIZE")
	batchSize, err = strconv.Atoi(batchSizeStr)
	if err != nil || batchSize < 0 || batchSize >= maxSliceSize {
		log.Printf("Unable to set batch size: %v, using default 5\n", err)
		batchSize = 5 // default size
	}
}

func getCpuUtil() (float64, error) {
	cpuPercent, err := cpu.Percent(0, false) // get overall cpu usage
	if err != nil {
		log.Printf("Cannot get CPU statistics: %v\n", err)
		return -1, err
	}
	return cpuPercent[0], nil
}

func getMemUtil() (float64, error) {
	memStat, err := mem.VirtualMemory()
	if err != nil {
		log.Printf("Cannot get memory statistics: %v\n", err)
		return -1, err
	}
	return memStat.UsedPercent, nil
}
