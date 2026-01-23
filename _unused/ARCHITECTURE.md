# AutoPrompt 项目架构文档

## 项目概述

AutoPrompt 是一个自动化的提示词优化系统，通过迭代优化来找到最佳的生成提示词。项目包含分类任务和生成任务两种类型的实验。

## 项目结构

```
AutoPrompt/
├── config/                      # 配置文件
│   ├── config_default.yml      # 默认配置（分类任务）
│   ├── config_benchmark.yml    # 基准测试配置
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
│   ├── predictor_completion/        # 完成任务预测器提示词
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
│   ├── estimator_argilla.py    # Argilla 评估器（未使用）
│   ├── estimator_llm_batch.py  # 批量 LLM 评估器（未使用）
│   ├── examples/               # 示例数据（未使用）
│   ├── meta_prompts_completion/  # 完成任务元提示词（未使用）
│   ├── meta_prompts_ranking/     # 排序任务元提示词（未使用）
│   ├── predictor/               # 预测器提示词（未使用）
│   ├── run_generation_task.py  # 旧版本生成任务脚本
│   ├── run_generation_task_v2.py  # 旧版本生成任务脚本
│   ├── benchmark_optimizer.py  # 基准优化器（未使用）
│   ├── run_benchmark_optimization.py  # 基准优化脚本（未使用）
│   ├── environment_dev.yml     # 开发环境配置（未使用）
│   ├── Pipfile                  # Pipenv 依赖文件（未使用）
│   ├── Pipfile.lock             # Pipenv 锁文件（未使用）
│   └── pyproject.toml           # 项目配置文件（未使用）
│
├── docs/                        # 文档
│   ├── architecture.md         # 架构文档
│   ├── examples.md             # 示例文档
│   ├── how-it-works.md         # 工作原理文档
│   ├── installation.md         # 安装文档
│   └── contributing.md         # 贡献指南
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
│   ├── pyproject.toml           # 项目配置
│   ├── requirements.txt         # Python 依赖
│   ├── Pipfile                  # Pipenv 依赖
│   ├── README.md                # 项目说明
│   ├── rerun.md                 # 实验运行记录
│   └── autoprompt.pdf           # 论文
│
└── __pycache__/                 # Python 缓存
```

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
- `predictor_completion/`: 完成任务的预测器提示词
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

## 已完成的实验

### 分类任务（3个）

1. **Spoiler Detection（剧透检测）**
   - 准确率：86.67% (13/15)
   - 数据文件：`dump/spoiler_detection/dataset.csv`

2. **Sentiment Analysis（情感分析）**
   - 准确率：60% (9/15) - 无提升
   - 数据文件：`dump/sentiment_analysis/dataset.csv`

3. **PG Detection（家长指导检测）**
   - 准确率：80% (12/15)
   - 数据文件：`dump/pg_detection/dataset.csv`

### 生成任务（1个）

1. **Movie Review Generation**
   - 最终分数：1.0（满分）
   - 数据文件：`dump/generation_task_v3/generator/dataset.csv`

## 未完成的实验

1. **消融实验**：需要修改代码以支持消融实验配置

## 依赖说明

### 依赖管理

项目使用 `requirements.txt` 进行依赖管理，这是最简单和最常用的方式。

### 核心依赖

- `pandas==1.5.3`: 数据处理
- `numpy==1.24.3`: 数值计算
- `scikit-learn==1.3.2`: 机器学习评估
- `langchain==0.2.7`: LLM 链
- `langchain_openai==0.1.20`: OpenAI 集成
- `openai==1.35.10`: OpenAI API
- `tiktoken==0.7.0`: Token 计数
- `tqdm==4.66.1`: 进度条
- `easydict==1.11`: 字典工具
- `schedule==1.2.1`: 任务调度
- `prodict==0.8.18`: 字典工具

### 可选依赖（已禁用）

- `faiss-cpu==1.7.4`: 语义采样（在配置中禁用）
- `sentence-transformers==2.2.2`: 语义采样（在配置中禁用）

### 未使用的依赖

- `argilla==1.25.0`: 标注平台（未使用）
- `wandb==0.16.0`: 实验跟踪（未使用）
- `transformers==4.35.2`: 模型库（未使用）
- `langchain-google-genai==1.0.8`: Google 集成（未使用）
- `pillow==10.2.0`: 图像处理（未使用）

### 安装依赖

```bash
pip install -r requirements.txt
```

### Python 版本

项目使用 Python 3.10.13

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

## 项目状态

- ✅ 分类任务实验：已完成（3/3）
- ✅ 生成任务实验：已完成（1/1）
- ❌ 消融实验：未完成（需要代码修改）

## 下一步

1. 实现消融实验功能
2. 增加实验步数以获得更好的结果
3. 分析已完成实验的详细结果
4. 优化 API 调用以提高效率