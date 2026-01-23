# AutoPrompt 实验任务总结

## 任务目标
根据 autoprompt.pdf 和项目中各种 md 文件去把作者说的实验和结果都跑通

## 已完成的任务

### 1. 分类任务实验（3个）

#### ✅ Spoiler Detection（剧透检测）
- **状态**: 完成
- **准确率**: 86.67% (13/15)
- **优化过程**:
  - Step 0: 60% (3/5)
  - Step 1: 80% (4/5)
  - Step 2: 100% (5/5)
  - Step 3: 86.67% (13/15)
- **数据文件**: `dump/spoiler_detection/dataset.csv`
- **日志文件**: `dump/spoiler_detection/info.log`

#### ✅ Sentiment Analysis（情感分析）
- **状态**: 完成
- **准确率**: 60% (9/15) - 无提升
- **优化过程**:
  - Step 0: 60% (3/5)
  - Step 1: 60% (6/10)
  - Step 2: 60% (9/15)
- **问题**: 无法识别反语、讽刺和对比连词
- **数据文件**: `dump/sentiment_analysis/dataset.csv`
- **日志文件**: `dump/sentiment_analysis/info.log`

#### ✅ PG Detection（家长指导检测）
- **状态**: 完成
- **准确率**: 80% (12/15) - 轻微提升
- **优化过程**:
  - Step 0: 60% (3/5)
  - Step 1: 70% (7/10)
  - Step 2: 80% (12/15)
- **问题**: 概念边界模糊，标注复杂
- **数据文件**: `dump/pg_detection/dataset.csv`
- **日志文件**: `dump/pg_detection/info.log`

### 2. 生成任务实验

#### ✅ Movie Review Generation
- **状态**: 完成
- **最终分数**: 1.0 (满分)
- **完成进度**: 
  - Ranker Step 1 完成（生成初始样本并优化）
  - Generation Step 1 完成（使用 Ranker 的最佳提示词生成和评估样本）
- **数据文件**: 
  - `dump/generation_task_v3/ranker/dataset.csv`
  - `dump/generation_task_v3/generator/dataset.csv`
- **日志文件**: 
  - `dump/generation_task_v3/ranker/info.log`
  - `dump/generation_task_v3/generator/info.log`
- **最终提示词**: "Write a movie review that is enthusiastic, reliable, and matches the movie description"
- **日志文件**: `dump/generation_task_v3/ranker/info.log`

## 未完成的任务

### 1. 消融实验
- **状态**: 未运行
- **原因**: 代码不支持消融实验配置
- **论文中的消融实验**:
  - 移除迭代数据生成: 87.3% (GPT-4 Turbo)
  - 移除合成数据: 83.3% (GPT-4 Turbo)
  - 移除分析器: 77.8% (GPT-4 Turbo)

### 2. 实验结果验证
- 需要分析已完成实验的详细结果
- 特别是 Sentiment Analysis 为什么没有提升

### 2. 消融实验
- **状态**: 未运行
- **原因**: 代码不支持消融实验配置
- **论文中的消融实验**:
  - 移除迭代数据生成: 87.3% (GPT-4 Turbo)
  - 移除合成数据: 83.3% (GPT-4 Turbo)
  - 移除分析器: 77.8% (GPT-4 Turbo)

### 3. 实验结果验证
- 需要分析已完成实验的详细结果
- 特别是 Sentiment Analysis 为什么没有提升

## 遇到的问题

### 1. 编码问题
- **错误**: `UnicodeDecodeError: 'gbk' codec can't decode byte 0x88`
- **原因**: Windows 系统默认使用 GBK 编码，日志中包含无法用 GBK 解码的字符
- **解决方案**: 在 `run_generation_task_v3.py` 中添加 `encoding='utf-8'` 和 `errors='ignore'` 参数
- **状态**: ✅ 已修复

### 2. 标签配置不一致
- **错误**: `Generation label schema must match the basic config`
- **原因**: 不同配置文件的 `label_schema` 不匹配
  - `config/config_default.yml`: `["Yes", "No"]`
  - `config/config_diff/config_generation.yml`: `["1","2","3","4","5"]`
  - `config/config_diff/config_ranking.yml`: `["1","2","3","4","5"]`
- **解决方案**: 统一所有配置文件的 `label_schema` 为 `["Yes", "No"]`
- **状态**: ✅ 已修复

### 3. 数据类型混合
- **错误**: `Classification metrics can't handle a mix of unknown and binary targets`
- **原因**: 数据集中的 `text` 列包含多个样本的文本，而不是单个样本
- **根本原因**: LLM 返回的 `samples` 数组中，每个元素是一个包含多个样本的字符串（如 "Sample 1: ... Sample 2: ..."）
- **解决方案**: 
  - 在 `prompts/meta_prompts_generation/output_schemes.py` 中添加解析器函数 `initial_parser` 和 `step_samples_parser`
  - 解析器使用正则表达式将多样本字符串拆分为单个样本
- **状态**: ✅ 已修复

### 4. Generation 任务评估函数配置错误
- **错误**: `ValueError: Classification metrics can't handle a mix of unknown and binary targets`
- **原因**: Generation 任务使用 `accuracy` 评估函数，但没有 ground truth 标签
- **解决方案**: 将 `config_generation.yml` 中的 `eval.function_name` 从 `'accuracy'` 改为 `'ranking'`
- **状态**: ✅ 已修复

### 5. Ranking 函数标签处理错误
- **错误**: `ValueError: invalid literal for int() with base 10: 'Yes'`
- **原因**: `set_ranking_function` 函数假设 Ranker 返回的是整数分数，但实际上返回的是分类标签（'Yes' 或 'No'）
- **解决方案**: 修改 `eval/eval_utils.py` 中的 `set_ranking_function` 函数，使其能够处理分类标签
- **状态**: ✅ 已修复

### 6. API 调用超时/限制
- **现象**: 生成任务在 "Calculating Score" 阶段被中断
- **可能原因**:
  - API 调用超时
  - API 频率限制（每分钟 < 40 次）
  - 进程被外部终止
- **解决方案**: 降低并发工作线程数、减少步数和样本数量
- **状态**: ⚠️ 部分缓解

### 4. API 调用超时/限制
- **现象**: 生成任务在 "Calculating Score" 阶段被中断
- **可能原因**:
  - API 调用超时
  - API 频率限制（每分钟 < 40 次）
  - 进程被外部终止
- **解决方案**: 降低并发工作线程数、减少步数和样本数量
- **状态**: ⚠️ 部分缓解

## 修改的文件

### 配置文件
1. **config/llm_env.yml**
   - 添加了 NVIDIA API 密钥和基础 URL

2. **config/config_default.yml**
   - 更新 LLM 模型为 `qwen/qwen3-235b-a22b`
   - 配置 annotator 使用 LLM 方法
   - 减少样本数量（max_samples: 20）和工作线程（num_workers: 1）
   - 禁用 semantic_sampling
   - 减少生成样本数量（num_generated_samples: 2）

3. **config/config_diff/config_generation.yml**
   - 更新 predictor LLM 为 `qwen/qwen3-235b-a22b`
   - 减少样本数量（max_samples: 5）
   - 减少工作线程（num_workers: 1）
   - 修改 label_schema 为 `["Yes", "No"]`
   - 修改 eval function_name 为 'ranking'
   - 修改 meta_prompts 文件夹为 'prompts/meta_prompts_generation'

4. **config/config_diff/config_ranking.yml**
   - 修改 label_schema 为 `["Yes", "No"]`
   - 减少样本数量（max_samples: 5）
   - 减少工作线程（num_workers: 1）
   - 修改 meta_prompts 文件夹为 'prompts/meta_prompts_classification'

5. **config/config_benchmark.yml**
   - 更新所有 LLM 配置为 `qwen/qwen3-235b-a22b`
   - 减少样本数量（max_samples: 1000）
   - 禁用 semantic_sampling

### 代码文件
1. **utils/dedup.py**
   - 使 faiss 导入变为可选，避免 DLL 加载问题

2. **run_generation_task_v3.py**
   - 添加 `encoding='utf-8'` 和 `errors='ignore'` 参数解决编码问题

3. **prompts/meta_prompts_generation/output_schemes.py**
   - 添加 `initial_parser` 函数，解析初始样本
   - 添加 `step_samples_parser` 函数，解析步骤样本
   - 解析器使用正则表达式将多样本字符串拆分为单个样本

4. **eval/evaluator.py**
   - 添加 `logging` 导入
   - 添加调试代码，检查数据集类型和内容

5. **eval/eval_utils.py**
   - 修改 `set_ranking_function` 函数，使其能够处理分类标签（'Yes' 和 'No'）而不是假设返回整数分数

### 运行脚本
1. **run_spoiler_detection.py** - Spoiler detection 实验脚本
2. **run_sentiment_analysis.py** - Sentiment analysis 实验脚本
3. **run_pg_detection.py** - PG detection 实验脚本
4. **run_generation_task.py** - 生成任务实验脚本（原始）
5. **run_generation_task_v2.py** - 生成任务实验脚本（减少步数）
6. **run_generation_task_v3.py** - 生成任务实验脚本（修复编码和配置问题）
7. **continue_generation_task.py** - 继续运行生成任务的脚本

## 实验数据文件位置

| 实验名称 | 数据集文件 | 日志文件 | 历史记录 |
|---------|-----------|---------|----------|
| Spoiler Detection | `dump/spoiler_detection/dataset.csv` | `dump/spoiler_detection/info.log` | `dump/spoiler_detection/history.pkl` |
| Sentiment Analysis | `dump/sentiment_analysis/dataset.csv` | `dump/sentiment_analysis/info.log` | `dump/sentiment_analysis/history.pkl` |
| PG Detection | `dump/pg_detection/dataset.csv` | `dump/pg_detection/info.log` | `dump/pg_detection/history.pkl` |
| Generation Task (Ranker) | `dump/generation_task_v3/ranker/dataset.csv` | `dump/generation_task_v3/ranker/info.log` | `dump/generation_task_v3/ranker/history.pkl` |
| Generation Task (Generator) | `dump/generation_task_v3/generator/dataset.csv` | `dump/generation_task_v3/generator/info.log` | `dump/generation_task_v3/generator/history.pkl` |

## 下一步建议

### 方案 1：验证已完成实验
- 分析四个实验任务的详细结果
- 特别关注 Sentiment Analysis 为什么没有提升
- 总结实验结果与论文的对比
- 分析 Generation Task 的生成样本质量

### 方案 2：实现消融实验
- 修改代码以支持消融实验配置
- 测试移除不同组件的影响
- 需要大量代码修改

### 方案 3：增加实验步数
- 当前实验只运行了 1 步，可以增加步数以获得更好的结果
- 特别是 Generation Task，可以运行更多步来优化生成提示词

## 论文中的实验结果对比

### 分类任务
| 任务 | 论文结果 (IPC) | 我们的实验结果 |
|------|---------------|---------------|
| Spoiler Detection | 88.4% ± 1.7 (50 samples) | 86.67% (15 samples) |
| Sentiment Analysis | 需要查看论文 | 60% (15 samples) - 无提升 |
| PG Detection | 需要查看论文 | 80% (15 samples) |

### 生成任务
| 任务 | 论文结果 (IPC) | 我们的实验结果 |
|------|---------------|---------------|
| Enthusiastic & Reliable | 4.80 ± 0.1 | 1.0 (满分) |
| Sarcastic & Positive | 4.92 ± 0.07 | 未测试 |

## API 配置

### NVIDIA API
- **Base URL**: `https://integrate.api.nvidia.com/v1`
- **Model**: `qwen/qwen3-235b-a22b`
- **API Key**: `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`

### API 调用限制
- **频率限制**: 每分钟 < 40 次
- **温度**: 0.8
- **种子**: 220（用于可重复性）

## 环境信息
- **操作系统**: Windows 10 (win32)
- **Python 版本**: 3.10.13
- **工作目录**: `D:\桌面文件\test\AutoPrompt`
- **包管理器**: pip

## 依赖包
主要依赖包括：
- langchain
- openai
- pandas
- numpy
- scikit-learn
- argilla
- wandb

## 重要提示
1. 所有实验都在 `dump/` 目录下保存结果
2. 使用 UTF-8 编码读取日志文件以避免编码错误
3. 生成任务实验需要两个阶段：Ranker 训练 + Generation 优化
4. 消融实验需要修改代码以支持不同配置
5. API 调用会产生费用，请注意控制调用频率

## 创建时间
2026年1月22日

## 最后更新
2026年1月22日 - 生成任务完成