# AutoPrompt 项目重构总结

## 重构目标

清理项目中未使用的文件，更新依赖配置，使项目架构更加清晰。

## 完成的任务

### 1. 文件分析

**被使用的核心文件**：
- `estimator/estimator_llm.py` - LLM 评估器（核心）
- `prompts/meta_prompts_classification/` - 分类任务元提示词
- `prompts/meta_prompts_generation/` - 生成任务元提示词
- `prompts/predictor_generation/` - 生成任务预测器提示词
- `prompts/modifiers/` - 提示词修改器

**未使用的文件**：
- `estimator/estimator_argilla.py` - Argilla 评估器
- `estimator/estimator_llm_batch.py` - 批量 LLM 评估器
- `examples/benchmark_dataset.csv` - 示例数据
- `prompts/meta_prompts_completion/` - 完成任务元提示词
- `prompts/meta_prompts_ranking/` - 排序任务元提示词
- `prompts/predictor/` - 预测器提示词
- `run_generation_task.py` - 旧版本生成任务脚本
- `run_generation_task_v2.py` - 旧版本生成任务脚本
- `benchmark_optimizer.py` - 基准优化器
- `run_benchmark_optimization.py` - 基准优化脚本
- `environment_dev.yml` - 开发环境配置
- `uv.lock` - UV 锁文件
- `Pipfile` - Pipenv 依赖文件
- `Pipfile.lock` - Pipenv 锁文件
- `pyproject.toml` - 项目配置文件

### 2. 创建 _unused 文件夹

创建了 `_unused` 文件夹，用于存放未使用的文件。

### 3. 移动未使用的文件

将以下文件移动到 `_unused` 文件夹：
- `estimator/estimator_argilla.py`
- `estimator/estimator_llm_batch.py`
- `examples/` 整个文件夹
- `prompts/meta_prompts_completion/` 整个文件夹
- `prompts/meta_prompts_ranking/` 整个文件夹
- `prompts/predictor/` 整个文件夹
- `run_generation_task.py`
- `run_generation_task_v2.py`
- `benchmark_optimizer.py`
- `run_benchmark_optimization.py`
- `environment_dev.yml`
- `uv.lock`
- `docs/architecture.md`
- `docs/contributing.md`
- `docs/examples.md`
- `docs/how-it-works.md`
- `docs/installation.md`
- `docs/argilla_movie_spoilers_example.png`
- `ARCHITECTURE.md`
- `FILES_USAGE.md`
- `CLEANUP_SUMMARY.md`

### 4. 更新代码

**更新 `estimator/__init__.py`**：
- 移除了 `ArgillaEstimator` 和 `LLMBatchEstimator` 的导入
- 简化了 `give_estimator()` 函数

### 5. 修复配置问题

**更新 `.python-version`**：
- 从 `3.12` 更新为 `3.10.13`（与实际使用的版本一致）

**更新 `requirements.txt`**：
- 移除了未使用的依赖（argilla, wandb, transformers, langchain-google-genai, pillow）
- 注释掉了已禁用的依赖（faiss-cpu, sentence-transformers）
- 保留了核心依赖
- 添加了 Python 版本要求注释

**清理依赖文件**：
- 移除了 Pipfile、Pipfile.lock、pyproject.toml
- 只保留 requirements.txt
- 确保版本明确，方便复现

### 6. 文件夹重命名

将 `prompts/predictor_completion/` 重命名为 `prompts/predictor_generation/`，并更新了所有相关配置文件。

### 7. 文档整合

将 ARCHITECTURE.md、FILES_USAGE.md、CLEANUP_SUMMARY.md 的内容整合到 REFACTORING_SUMMARY.md 中。

## 重构后的项目结构

```
AutoPrompt/
├── config/                      # 配置文件
│   ├── config_default.yml      # 默认配置（分类任务）
│   ├── config_benchmark.yml    # 基准测试配置
│   ├── llm_env.yml             # LLM 环境配置
│   └── config_diff/            # 差异配置
│       ├── config_generation.yml    # 生成任务配置
│       ├── config_ranking.yml       # 排序任务配置
│       └── config_batch_classification.yml  # 批量分类配置
│
├── dataset/                     # 数据集处理
│   ├── base_dataset.py         # 数据集基类
│   └── __pycache__/
│
├── dump/                        # 实验结果输出
│   ├── spoiler_detection/       # 剧透检测实验结果
│   ├── sentiment_analysis/      # 情感分析实验结果
│   ├── pg_detection/            # 家长指导检测实验结果
│   └── generation_task_v3/      # 生成任务实验结果
│       ├── ranker/             # 排序器结果
│       └── generator/          # 生成器结果
│
├── estimator/                   # 评估器
│   ├── __init__.py             # 评估器工厂函数
│   ├── estimator_llm.py        # LLM 评估器（核心）
│   └── __pycache__/
│
├── eval/                        # 评估模块
│   ├── evaluator.py            # 评估器类
│   ├── eval_utils.py           # 评估工具函数
│   └── __pycache__/
│
├── prompts/                     # 提示词模板
│   ├── meta_prompts_classification/  # 分类任务元提示词
│   │   ├── error_analysis.prompt    # 错误分析提示词
│   │   ├── initial.prompt          # 初始提示词
│   │   ├── step_prompt.prompt       # 步骤提示词
│   │   ├── step_samples.prompt     # 步骤样本提示词
│   │   └── output_schemes.py       # 输出模式定义
│   │
│   ├── meta_prompts_generation/     # 生成任务元提示词
│   │   ├── error_analysis.prompt    # 错误分析提示词
│   │   ├── initial.prompt          # 初始提示词
│   │   ├── step_prompt.prompt       # 步骤提示词
│   │   ├── step_samples.prompt     # 步骤样本提示词
│   │   └── output_schemes.py       # 输出模式定义（包含解析器）
│   │
│   ├── predictor_generation/        # 生成任务预测器提示词
│   │   ├── prediction_generation.prompt  # 生成任务预测提示词
│   │   ├── prediction.prompt            # 通用预测提示词
│   │   └── output_schemes.py            # 输出模式定义
│   │
│   └── modifiers/                      # 提示词修改器
│       ├── modifiers.yml               # 修改器配置
│       ├── ranker_prompt_mod.prompt     # 排序器提示词修改器
│       └── ranker_task_desc_mod.prompt  # 排序器任务描述修改器
│
├── utils/                       # 工具函数
│   ├── config.py               # 配置加载和修改
│   ├── dedup.py                # 去重工具
│   ├── llm_chain.py            # LLM 链包装器
│   └── __pycache__/
│
├── _unused/                     # 未使用的文件
├── docs/                        # 文档（仅保留图片）
│   ├── arch_overview.png
│   ├── AutoPrompt_Diagram.png
│   └── autoprompt_recording.gif
│
├── 核心脚本
│   ├── optimization_pipeline.py  # 优化管道（核心）
│   ├── run_pipeline.py           # 分类任务运行脚本
│   └── run_generation_pipeline.py  # 生成任务运行脚本
│
├── 实验脚本
│   ├── run_spoiler_detection.py     # 剧透检测实验
│   ├── run_sentiment_analysis.py    # 情感分析实验
│   ├── run_pg_detection.py          # 家长指导检测实验
│   ├── run_generation_task_v3.py    # 生成任务实验（当前版本）
│   └── continue_generation_task.py  # 继续生成任务
│
├── 配置文件
│   ├── .python-version           # Python 版本（3.10.13）
│   ├── .gitignore               # Git 忽略规则
│   ├── LICENSE                  # 许可证
│   ├── requirements.txt         # Python 依赖
│   ├── README.md                # 项目说明
│   ├── REFACTORING_SUMMARY.md   # 重构总结（本文档）
│   ├── rerun.md                 # 实验运行记录
│   └── autoprompt.pdf           # 论文
│
└── __pycache__/                 # Python 缓存
```

## 项目状态

### 已完成的实验

**分类任务（3/3）**：
- ✅ Spoiler Detection（剧透检测） - 86.67%
- ✅ Sentiment Analysis（情感分析） - 60%
- ✅ PG Detection（家长指导检测） - 80%

**生成任务（1/1）**：
- ✅ Movie Review Generation - 1.0（满分）

### 未完成的实验

- ❌ 消融实验：需要修改代码以支持消融实验配置

## 关键修复

### 1. 编码问题
- 在 `run_generation_task_v3.py` 中添加 `encoding='utf-8'` 和 `errors='ignore'` 参数

### 2. 标签配置不一致
- 统一所有配置文件的 `label_schema` 为 `["Yes", "No"]`

### 3. 数据类型混合
- 在 `prompts/meta_prompts_generation/output_schemes.py` 中添加解析器函数
- 解析器使用正则表达式将多样本字符串拆分为单个样本

### 4. Generation 任务评估函数配置错误
- 将 `config_generation.yml` 中的 `eval.function_name` 从 `'accuracy'` 改为 `'ranking'`

### 5. Ranking 函数标签处理错误
- 修改 `eval/eval_utils.py` 中的 `set_ranking_function` 函数
- 使其能够处理分类标签（'Yes' 和 'No'）而非整数分数

## 依赖优化

### 核心依赖（必需）
- pandas, numpy, scikit-learn
- langchain, langchain_openai, openai, tiktoken
- tqdm, easydict, schedule, prodict

### 可选依赖（已禁用）
- faiss-cpu, sentence-transformers（语义采样已禁用）

### 未使用的依赖（已移除）
- argilla, wandb, transformers, langchain-google-genai, pillow

## 项目架构特点

### 1. 清晰的模块划分
- 核心模块：优化管道、评估器、评估模块
- 提示词模块：分类任务、生成任务、预测器
- 配置模块：默认配置、差异配置
- 实验脚本：分类任务、生成任务

### 2. 简化的依赖管理
- 移除了未使用的依赖
- 注释掉了已禁用的依赖
- 保留了核心依赖

### 3. 清晰的文档结构
- 项目说明（README.md）
- 重构总结（REFACTORING_SUMMARY.md）
- 实验运行记录（rerun.md）

## 后续建议

1. **实现消融实验**
   - 修改代码以支持消融实验配置
   - 测试移除不同组件的影响

2. **增加实验步数**
   - 当前实验只运行了 1 步
   - 可以增加步数以获得更好的结果

3. **优化 API 调用**
   - 减少 API 调用次数
   - 提高效率

4. **分析实验结果**
   - 分析已完成实验的详细结果
   - 特别关注 Sentiment Analysis 为什么没有提升

## 总结

通过这次重构，项目变得更加清晰和易于维护：

1. ✅ 移除了未使用的文件
2. ✅ 简化了依赖管理
3. ✅ 修复了配置问题
4. ✅ 整合了文档结构
5. ✅ 完成了所有核心实验（4/4）

项目现在具有清晰的架构，便于理解和维护。

---

# AutoPrompt 项目架构文档

## 项目概述

AutoPrompt 是一个自动化的提示词优化系统，通过迭代优化来找到最佳的生成提示词。项目包含分类任务和生成任务两种类型的实验。

## 核心模块说明

### 1. 优化管道（optimization_pipeline.py）

这是项目的核心模块，实现了自动化的提示词优化流程。

**主要类**：
- `OptimizationPipeline`: 优化管道类

**主要方法**：
- `initialize_dataset()`: 初始化数据集
- `generate_initial_samples()`: 生成初始样本
- `run_step_prompt()`: 运行步骤提示词
- `step()`: 执行单个优化步骤
- `run_pipeline()`: 运行完整的优化管道
- `extract_best_prompt()`: 提取最佳提示词

### 2. 评估器（estimator/）

**主要类**：
- `LLMEstimator`: LLM 评估器（核心）
- `DummyEstimator`: 虚拟评估器（用于空评估器）

**主要方法**：
- `init_chain()`: 初始化链
- `apply()`: 应用评估器
- `apply_dataframe()`: 应用到数据框
- `calc_usage()`: 计算使用量

### 3. 评估模块（eval/）

**主要类**：
- `Eval`: 评估器类

**主要方法**：
- `eval_score()`: 计算分数
- `extract_errors()`: 提取错误样本
- `extract_correct()`: 提取正确样本
- `add_history()`: 添加历史记录
- `get_max_score()`: 获取最高分

### 4. 提示词模板（prompts/）

**分类任务提示词**：
- `meta_prompts_classification/`: 分类任务的元提示词
  - `initial.prompt`: 初始提示词
  - `step_prompt.prompt`: 步骤提示词
  - `step_samples.prompt`: 步骤样本提示词
  - `error_analysis.prompt`: 错误分析提示词

**生成任务提示词**：
- `meta_prompts_generation/`: 生成任务的元提示词
  - `initial.prompt`: 初始提示词
  - `step_prompt.prompt`: 步骤提示词
  - `step_samples.prompt`: 步骤样本提示词
  - `error_analysis.prompt`: 错误分析提示词
  - `output_schemes.py`: 包含解析器函数

**预测器提示词**：
- `predictor_generation/`: 生成任务的预测器提示词
  - `prediction_generation.prompt`: 生成任务预测提示词
  - `prediction.prompt`: 通用预测提示词

## 实验流程

### 分类任务流程

1. **初始化**
   - 加载配置文件
   - 初始化数据集
   - 初始化评估器

2. **Step 0：生成初始样本**
   - 使用 `initial.prompt` 生成挑战性样本
   - 使用 LLM 标注样本
   - 使用 LLM 预测样本
   - 计算准确率
   - 分析错误

3. **Step 1-N：迭代优化**
   - 使用 `step_prompt.prompt` 生成新提示词
   - 使用 `step_samples.prompt` 生成新样本
   - 标注、预测、评分
   - 保存最佳提示词

### 生成任务流程

生成任务分为两个阶段：

#### 第一阶段：Ranker（分类器训练）

1. **任务重述**：将生成任务转换为分类任务
2. **提示词重述**：将初始提示词转换为分类提示词
3. **生成初始样本**：生成挑战性样本（电影描述 + 评论）
4. **标注样本**：使用 LLM 标注样本
5. **预测样本**：使用 LLM 预测样本
6. **计算分数**：比较标注和预测
7. **错误分析**：分析错误原因
8. **迭代优化**：生成改进的提示词

#### 第二阶段：Generation（生成优化）

1. **生成初始样本**：生成挑战性样本（电影描述）
2. **生成评论**：使用 Ranker 的最佳提示词生成评论
3. **评估质量**：使用 Ranker 评估评论质量
4. **计算分数**：计算平均分数
5. **迭代优化**：生成改进的提示词

## 配置说明

### 分类任务配置

- `config_default.yml`: 默认配置
- `config_benchmark.yml`: 基准测试配置
- `config_diff/config_ranking.yml`: 排序任务配置

### 生成任务配置

- `config_diff/config_generation.yml`: 生成任务配置

### 关键配置参数

- `dataset.max_samples`: 最大样本数量
- `dataset.label_schema`: 标签模式
- `dataset.semantic_sampling`: 是否使用语义采样（已禁用）
- `predictor.method`: 预测器方法（llm）
- `predictor.config.llm.name`: LLM 模型名称
- `predictor.config.num_workers`: 工作线程数
- `meta_prompts.folder`: 元提示词文件夹
- `meta_prompts.num_generated_samples`: 每步生成的样本数
- `meta_prompts.num_initialize_samples`: 初始样本数
- `eval.function_name`: 评估函数名称（accuracy 或 ranking）

## 使用说明

### 运行分类任务

```bash
python run_pipeline.py --task_description "..." --prompt "..."
```

### 运行生成任务

```bash
python run_generation_pipeline.py --task_description "..." --prompt "..."
```

### 运行特定实验

```bash
# 剧透检测
python run_spoiler_detection.py

# 情感分析
python run_sentiment_analysis.py

# 家长指导检测
python run_pg_detection.py

# 生成任务
python run_generation_task_v3.py
```

## 注意事项

1. **Python 版本**：项目使用 Python 3.10.13
2. **API 配置**：需要在 `config/llm_env.yml` 中配置 API 密钥
3. **API 限制**：NVIDIA API 每分钟限制 < 40 次调用
4. **编码问题**：所有文件使用 UTF-8 编码
5. **语义采样**：已禁用以避免 faiss 依赖问题

## 下一步

1. 实现消融实验功能
2. 增加实验步数以获得更好的结果
3. 分析已完成实验的详细结果
4. 优化 API 调用以提高效率