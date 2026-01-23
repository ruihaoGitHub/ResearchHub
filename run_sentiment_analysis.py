#!/usr/bin/env python
import subprocess
import sys

# 运行 Sentiment analysis 实验的脚本
command = [
    sys.executable,
    "run_pipeline.py",
    "--prompt", "Does this movie review have a positive sentiment? answer Yes or No",
    "--task_description", "Assistant is an expert classifier that will classify a movie review, and let the user know if it has a positive sentiment.",
    "--num_steps", "3",
    "--output_dump", "dump/sentiment_analysis"
]

print("Running Sentiment analysis experiment...")
print("Command:", " ".join(command))

subprocess.run(command)