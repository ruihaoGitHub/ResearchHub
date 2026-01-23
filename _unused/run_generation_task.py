#!/usr/bin/env python
import subprocess
import sys

# 运行生成任务实验的脚本
command = [
    sys.executable,
    "run_generation_pipeline.py",
    "--prompt", "Write a movie review that is enthusiastic, reliable, and matches the movie description",
    "--task_description", "Assistant is an expert writer that will generate enthusiastic, reliable, and accurate movie reviews based on the given movie description.",
    "--num_ranker_steps", "3",
    "--num_generation_steps", "3",
    "--output_dump", "dump/generation_task"
]

print("Running generation task experiment...")
print("Command:", " ".join(command))

subprocess.run(command)