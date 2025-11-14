# locustfile.py
from locust import HttpUser, task, between
import random

class DashboardUser(HttpUser):
    wait_time = between(2, 5)  # Wait 2-5 seconds between requests
    
    def on_start(self):
        """Called when user starts - fetch list of hosts"""
        try:
            response = self.client.get("/dashboard/hosts")
            if response.status_code == 200:
                data = response.json()
                self.hosts = data.get("hosts", [])
                if not self.hosts:
                    # Fallback if no hosts found
                    self.hosts = ["ip-172-31-82-203.ec2.internal"]
            else:
                self.hosts = ["ip-172-31-82-203.ec2.internal"]
        except Exception as e:
            print(f"Error fetching hosts: {e}")
            self.hosts = ["ip-172-31-82-203.ec2.internal"]
        
        print(f"User started. Testing with {len(self.hosts)} hosts")
    
    @task(3)
    def get_cpu_metrics(self):
        """Most common task - get CPU metrics for a host"""
        if self.hosts:
            host = random.choice(self.hosts)
            self.client.get(
                f"/dashboard/cpu?h={host}&l=50",
                name="/dashboard/cpu"
            )
    
    @task(3)
    def get_memory_metrics(self):
        """Get memory metrics for a host"""
        if self.hosts:
            host = random.choice(self.hosts)
            self.client.get(
                f"/dashboard/memory?h={host}&l=50",
                name="/dashboard/memory"
            )
    
    @task(1)
    def get_hosts(self):
        """Refresh host list (less frequent)"""
        self.client.get("/dashboard/hosts")
    
    @task(1)
    def get_large_history(self):
        """Request larger history (heavier query)"""
        if self.hosts:
            host = random.choice(self.hosts)
            self.client.get(
                f"/dashboard/cpu?h={host}&l=100",
                name="/dashboard/cpu?l=100"
            )