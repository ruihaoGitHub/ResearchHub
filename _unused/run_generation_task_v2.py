import subprocess
import sys
import os

os.chdir(r'D:\桌面文件\test\AutoPrompt')

# 运行生成任务实验，减少步数
cmd = [
    sys.executable,
    'run_generation_pipeline.py',
    '--task_description', 'Assistant is an expert writer that will generate enthusiastic, reliable, and accurate movie reviews based on the given movie description.',
    '--prompt', 'Write a movie review that is enthusiastic, reliable, and matches the movie description',
    '--num_ranker_steps', '2',
    '--num_generation_steps', '2',
    '--output_dump', 'dump/generation_task_v2'
]

print("Running generation task experiment...")
print(f"Command: {' '.join(cmd)}")
print()

result = subprocess.run(cmd, capture_output=True, text=True)

print("STDOUT:")
print(result.stdout)
print()
print("STDERR:")
print(result.stderr)
print()
print(f"Return code: {result.returncode}")