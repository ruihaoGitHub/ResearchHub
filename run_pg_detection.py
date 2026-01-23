#!/usr/bin/env python
import subprocess
import sys

# 运行 PG detection 实验的脚本
command = [
    sys.executable,
    "run_pipeline.py",
    "--prompt", "Does this movie contain adult content? answer Yes or No",
    "--task_description", "Assistant is an expert classifier that will classify a movie review, and let the user know if it contains adult content.",
    "--num_steps", "3",
    "--output_dump", "dump/pg_detection"
]

print("Running PG detection experiment...")
print("Command:", " ".join(command))

subprocess.run(command)