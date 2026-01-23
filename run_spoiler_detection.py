#!/usr/bin/env python
import subprocess
import sys

# 运行 Spoiler detection 实验的脚本
command = [
    sys.executable,
    "run_pipeline.py",
    "--prompt", "Does this movie review contain a spoiler? answer Yes or No",
    "--task_description", "Assistant is an expert classifier that will classify a movie review, and let the user know if it contains a spoiler for the reviewed movie or not.",
    "--num_steps", "3",
    "--output_dump", "dump/spoiler_detection"
]

print("Running Spoiler detection experiment...")
print("Command:", " ".join(command))

subprocess.run(command)