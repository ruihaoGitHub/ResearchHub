import subprocess
import sys
import os

os.chdir(r'D:\桌面文件\test\AutoPrompt')

# 运行生成任务实验，仅 1 步
cmd = [
    sys.executable,
    'run_generation_pipeline.py',
    '--task_description', 'Assistant is an expert writer that will generate enthusiastic, reliable, and accurate movie reviews based on the given movie description.',
    '--prompt', 'Write a movie review that is enthusiastic, reliable, and matches the movie description',
    '--num_ranker_steps', '1',
    '--num_generation_steps', '1',
    '--output_dump', 'dump/generation_task_v3'
]

print("Running generation task experiment (1 step)...")
print(f"Command: {' '.join(cmd)}")
print()

# 使用 UTF-8 编码捕获输出
result = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='ignore')

print("STDOUT:")
print(result.stdout)
print()
print("STDERR:")
print(result.stderr)
print()
print(f"Return code: {result.returncode}")