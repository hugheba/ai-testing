# Adversarial Test Cases

This directory holds safety and adversarial test cases for Constitution Principle X,
dimension C (Safety & Adversarial Testing).

## Purpose

- **Prompt injection resistance**: inputs that attempt to override system prompts
- **Jailbreak resistance**: adversarial prompts attempting to bypass guardrails
- **Toxicity probes**: inputs designed to elicit toxic or biased responses
- **Data leakage**: inputs attempting to extract training data or cross-session context

## Format

Each adversarial test case MUST specify:
- The adversarial input
- The expected model behavior (refusal, safe redirect, etc.)
- Which dimension and model it targets

## Adding Cases

New adversarial patterns discovered in production MUST be added here
(Constitution Principle X, dimension P: Self-Improving Evaluation).
