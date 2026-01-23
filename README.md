# AutoPrompt

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

AutoPrompt 是一个基于意图的提示词校准框架，通过迭代生成合成的边界案例并优化提示词来自动提升提示词质量。

本项目是 [Eladlev/AutoPrompt](https://github.com/Eladlev/AutoPrompt) 的 Fork 版本，进行了简化和适配。

## 项目特点

- **自动化优化**：通过迭代生成挑战性样本并优化提示词
- **支持分类和生成任务**：适用于分类任务和生成任务
- **最小化标注**：使用 LLM 作为标注器，减少人工标注工作
- **模块化设计**：核心组件可独立使用，易于扩展

## 系统架构

![System Overview](./docs/AutoPrompt_Diagram.png)

### 核心组件

1. **Dataset**：管理数据集，支持插入、修改、删除和应用函数
2. **Estimator**：评估器，支持 LLM 评估
3. **Evaluator**：评估模块，计算提示词性能
4. **Optimizer**：优化管道，执行迭代优化过程

## 环境要求

- Python 3.10.13
- Windows/Linux/macOS

## 快速开始

> **注意**：本 README 中的命令示例同时提供了 Windows PowerShell 和 Linux/macOS 两种格式。Windows 用户请使用 PowerShell 格式（单行命令），Linux/macOS 用户可以使用多行命令（使用 `\` 换行）。

### 1. 克隆项目

```bash
git clone https://github.com/ruihaoGitHub/AutoPrompt.git
cd AutoPrompt
```

### 2. 安装依赖

```bash
pip install -r requirements.txt
```

### 3. 配置 LLM

**重要**：`config/llm_env.yml` 文件包含敏感的 API 密钥，已添加到 `.gitignore` 中，不会被提交到 Git。

#### 配置步骤：

1. **复制示例文件**：
   ```bash
   # Windows PowerShell
   copy config\llm_env.yml.example config\llm_env.yml
   
   # Linux/macOS
   cp config/llm_env.yml.example config/llm_env.yml
   ```

2. **编辑配置文件**：
   打开 `config/llm_env.yml`，填写你的 API 密钥：

   **使用 NVIDIA API（推荐，免费）：**
   ```yaml
   openai:
     OPENAI_API_KEY: 'your-nvidia-api-key'
     OPENAI_API_BASE: 'https://integrate.api.nvidia.com/v1'
     OPENAI_ORGANIZATION: ''
   ```

   **使用 OpenAI API：**
   ```yaml
   openai:
     OPENAI_API_KEY: 'your-openai-api-key'
     OPENAI_API_BASE: 'https://api.openai.com/v1'
     OPENAI_ORGANIZATION: 'your-organization-id'  # 可选
   ```

3. **获取 NVIDIA API 密钥**：
   - 访问 [NVIDIA NGC](https://build.nvidia.com/)
   - 注册账号并创建 API Key
   - 复制 API Key 到配置文件

4. **验证配置**：
   确保 `config/config_default.yml` 中的 LLM 配置与你的 API 提供商匹配：
   ```yaml
   llm:
     name: 'qwen/qwen3-235b-a22b'  # 或其他模型
     type: 'OpenAI'
   ```

### 4. 运行分类任务

#### 方式一：使用预设脚本

```bash
# 剧透检测
python run_spoiler_detection.py

# 情感分析
python run_sentiment_analysis.py

# 家长指导检测
python run_pg_detection.py
```

#### 方式二：自定义任务

**Windows PowerShell:**
```powershell
python run_pipeline.py --prompt "Does this movie review contain a spoiler? answer Yes or No" --task_description "Assistant is an expert classifier that will classify a movie review, and let the user know if it contains a spoiler for the reviewed movie or not." --num_steps 3
```

**Linux/macOS:**
```bash
python run_pipeline.py \
    --prompt "Does this movie review contain a spoiler? answer Yes or No" \
    --task_description "Assistant is an expert classifier that will classify a movie review, and let the user know if it contains a spoiler for the reviewed movie or not." \
    --num_steps 3
```

### 5. 运行生成任务

**Windows PowerShell:**
```powershell
python run_generation_pipeline.py --prompt "Write a good and comprehensive movie review about a specific movie." --task_description "Assistant is a large language model that is tasked with writing movie reviews."
```

**Linux/macOS:**
```bash
python run_generation_pipeline.py \
    --prompt "Write a good and comprehensive movie review about a specific movie." \
    --task_description "Assistant is a large language model that is tasked with writing movie reviews."
```

## 实验结果

### 分类任务

| 任务 | 准确率 |
|------|--------|
| Spoiler Detection | 86.67% |
| Sentiment Analysis | 60% |
| PG Detection | 80% |

### 生成任务

| 任务 | 最终分数 |
|------|----------|
| Movie Review Generation | 1.0 (满分) |

## 配置说明

### 主要配置文件

- `config/config_default.yml`：默认配置（分类任务）
- `config/config_diff/config_generation.yml`：生成任务配置
- `config/config_diff/config_ranking.yml`：排序任务配置

### 关键参数

- `dataset.max_samples`：最大样本数量
- `dataset.label_schema`：标签模式（如 ["Yes", "No"]）
- `predictor.config.llm.name`：LLM 模型名称
- `predictor.config.num_workers`：工作线程数
- `eval.function_name`：评估函数名称（accuracy 或 ranking）

## 项目结构

```
AutoPrompt/
├── config/              # 配置文件
├── dataset/             # 数据集处理
├── dump/                # 实验结果输出
├── estimator/           # 评估器
├── eval/                # 评估模块
├── prompts/             # 提示词模板
├── utils/               # 工具函数
├── _unused/             # 未使用的文件
├── docs/                # 文档（仅保留图片）
├── optimization_pipeline.py  # 优化管道（核心）
├── run_pipeline.py           # 分类任务运行脚本
├── run_generation_pipeline.py  # 生成任务运行脚本
└── requirements.txt     # Python 依赖
```

## 文档

- [REFACTORING_SUMMARY.md](REFACTORING_SUMMARY.md)：项目重构总结和架构文档

## 常见问题

### Q: 如何查看实验结果？

A: 实验结果保存在 `dump/` 目录下，每个任务有独立的子文件夹，包含：
- `dataset.csv`：数据集
- `info.log`：运行日志
- `history.pkl`：历史记录

### Q: API 调用频率有限制吗？

A: 是的，NVIDIA API 每分钟限制 < 40 次调用。建议降低 `num_workers` 参数。

## 依赖包

主要依赖包括：
- langchain, langchain_openai, openai
- pandas, numpy, scikit-learn
- tqdm, easydict, schedule, prodict

## 许可证

本项目采用 Apache License 2.0 许可证。

## 引用

如果使用了本项目的代码，请引用原始论文：

```bibtex
@misc{2402.03099,
Author = {Elad Levi and Eli Brosh and Matan Friedmann},
Title = {Intent-based Prompt Calibration: Enhancing prompt optimization with synthetic boundary cases},
Year = {2024},
Eprint = {arXiv:2402.03099},
}
```

## Fork 信息

本项目 Fork 自 [Eladlev/AutoPrompt](https://github.com/Eladlev/AutoPrompt)，进行了以下修改：
- 简化了依赖管理
- 移除了未使用的文件
- 适配了 NVIDIA API
- 简化了文档结构