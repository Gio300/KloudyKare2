# Kloudy Kare - United Family Caregivers Platform

A comprehensive healthcare management platform built with Docker containers, AI-powered assistance, and phase-gated deployment.

## Architecture Overview

This project uses a containerized architecture with three deployment phases:
- **Testing Phase**: Development and testing (ports 8717, 7010)
- **Online Test Phase**: Staging environment (ports 7178, 7110) 
- **Live Phase**: Production environment (ports 80/443)

## Core Components

- **AI Brain**: Ollama with LLaMA 3.3 for intelligent assistance
- **MCP Guardrails**: Policy enforcement and conversation management
- **Dual Database**: PostgreSQL with pgvector + SQLite for different data needs
- **Agent System**: Containerized agents for task execution
- **API Gateway**: MCP-managed API connections and data flow

## Phase Gates

Everything starts in **testing phase** by default. Components are promoted through phases based on contract fulfillment:

1. **Testing** → **Online Test**: When contracts pass testing validation
2. **Online Test** → **Live**: When real-world testing succeeds

## Contract-Based Architecture

All functionality is organized by contracts in `/contracts/` with:
- Specification files defining inputs/outputs
- Sequence files defining execution flow
- Portable containers for phase promotion

## Quick Start

```bash
# Testing Phase
docker-compose -f docker/compose.testing.yml up

# Access points:
# Agent UI: http://localhost:8717
# API: http://localhost:7010
```

## Project Structure

See individual component READMEs for detailed documentation:
- `/api/` - Backend API and services
- `/agent-ui/` - Web interface for agents
- `/mcp/` - MCP guardrails and policies
- `/contracts/` - Contract specifications and sequences
- `/docker/` - Docker compose files for all phases
