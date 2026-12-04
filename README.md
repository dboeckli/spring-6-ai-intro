# Introduction to Spring AI

[![Maven Build](https://github.com/dboeckli/spring-6-ai-intro/actions/workflows/maven-build.yml/badge.svg)](https://github.com/dboeckli/spring-6-ai-intro/actions/workflows/maven-build.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=dboeckli_spring-6-ai-intro&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=dboeckli_spring-6-ai-intro)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=dboeckli_spring-6-ai-intro&metric=coverage)](https://sonarcloud.io/summary/new_code?id=dboeckli_spring-6-ai-intro)
[![Maintainability Rating](https://sonarcloud.io/api/project_badges/measure?project=dboeckli_spring-6-ai-intro&metric=sqale_rating)](https://sonarcloud.io/summary/new_code?id=dboeckli_spring-6-ai-intro)
[![Reliability Rating](https://sonarcloud.io/api/project_badges/measure?project=dboeckli_spring-6-ai-intro&metric=reliability_rating)](https://sonarcloud.io/summary/new_code?id=dboeckli_spring-6-ai-intro)
[![Security Rating](https://sonarcloud.io/api/project_badges/measure?project=dboeckli_spring-6-ai-intro&metric=security_rating)](https://sonarcloud.io/summary/new_code?id=dboeckli_spring-6-ai-intro)

This repository contains source code examples for Spring AI.
This project uses private Docker repositories and GitHub, requiring specific deployment configurations for secure access and management.

Application runs on port 8080/30080

## Architecture Overview

```mermaid
graph LR
    Client(["Client"])

    subgraph App ["Spring Boot / Spring AI :8080"]
        QuestionController["QuestionController\n/ask · /capital · /capitalWithInfo"]
        ChatController["ChatController\n/api/chat"]
        OpenAIService["OpenAIService\nChatModel + PromptTemplate"]
        ChatClientService["ChatClientService\nChatClient"]
        QuestionController --> OpenAIService
        ChatController --> ChatClientService
    end

    subgraph External ["External Service"]
        OpenAI["OpenAI API\ngpt-4o"]
    end

    Client <-->|"HTTP / JSON"| QuestionController
    Client <-->|"HTTP / JSON"| ChatController
    OpenAIService <-->|"chat completions"| OpenAI
    ChatClientService <-->|"chat completions"| OpenAI
```

## AI Test Prompts

A collection of AI test prompts can be found in the [AI-Test.md](AI-Test.md) file. These prompts were developed by Mathew Berman to test and evaluate the capabilities of different AI models.

## 1. OpenAI Platform and Monitoring

### 1.1 Important URLs

- Main Platform: https://platform.openai.com/
- API Usage and Consumption: https://platform.openai.com/usage
- Billing Details: https://platform.openai.com/settings/organization/billing/overview
- API Keys: https://platform.openai.com/api-keys

### 1.2 Monitoring Information

#### Usage Dashboard

- Current consumption
- Historical usage
- Model-specific breakdown
- Cost estimates

#### Billing Dashboard

- Current balance
- Payment history
- Subscription details
- Usage limits

### 1.3 API Key Configuration

The Openai key (OPENAI_API_KEY) has been placed as environment variable in:
* Junit
* Maven
* Spring Boot Runner and Unit Tests: run PowerShell script set-openapi-key-as-env.ps1.run.xml via intellij run config.
This script sets the environment variables by creating and using the file:
File: [.run/.openapi-key-env](.run/.openapi-key-env)

For local development you need to set:
Set the OPENAI_API_KEY in Windows Credentials as Generic Credential:
- Internet or network address: OPENAI_API_KEY
- Username: OPENAI_API_KEY
- Password: key from keypass

## Deployment with Helm

Be aware that we are using a different namespace here (not default).

To run maven filtering for destination target/helm

```bash
mvn clean install -DskipTests 
```

Go to the directory where the tgz file has been created after 'mvn install'

```powershell
cd target/helm/repo
```

unpack

```powershell
$file = Get-ChildItem -Filter spring-6-ai-intro-chart-*.tgz | Select-Object -First 1
tar -xvf $file.Name
```

install (the chart requires the OpenAI key and the Docker Hub credentials for the registry pull secret)

```powershell
$APPLICATION_NAME = Get-ChildItem -Directory | Where-Object { $_.LastWriteTime -ge $file.LastWriteTime } | Select-Object -ExpandProperty Name

$OPENAI_API_KEY = Read-Host "Enter your OpenAI API Key (OPENAI_API_KEY)" -AsSecureString
$DOCKER_USER = "domboeckli"
$DOCKER_TOKEN = Read-Host "Enter your Docker token (DOCKER_TOKEN)" -AsSecureString
$OPENAI_API_KEY_PLAIN = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($OPENAI_API_KEY))
$DOCKER_TOKEN_PLAIN = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($DOCKER_TOKEN))

helm upgrade --install $APPLICATION_NAME ./$APPLICATION_NAME `
    --namespace spring-6-ai-intro `
    --create-namespace `
    --wait `
    --timeout 8m `
    --debug `
    --render-subchart-notes `
    --set openai.apiKey="$OPENAI_API_KEY_PLAIN" `
    --set docker.dockerUser="$DOCKER_USER" `
    --set docker.dockerToken="$DOCKER_TOKEN_PLAIN"
```

show logs

```powershell
kubectl get pods -n spring-6-ai-intro
```

replace $POD with pods from the command above

```powershell
kubectl logs $POD -n spring-6-ai-intro --all-containers
```

test

```powershell
helm test $APPLICATION_NAME --namespace spring-6-ai-intro --logs
```

uninstall

```powershell
helm uninstall $APPLICATION_NAME --namespace spring-6-ai-intro
```

delete all

```powershell
kubectl delete all --all -n spring-6-ai-intro
```

create busybox sidecar

```powershell
kubectl run busybox-test --rm -it --image=busybox:1.36 --namespace=spring-6-ai-intro --command -- sh
```

You can use the actuator rest call to verify via port 30080

## Sandbox

Development in an isolated Docker sandbox via [opencode-sandbox-kit](https://codeberg.org/dboeckli/opencode-sandbox-kit).
Prerequisites: `sbx` CLI, secrets (`sbx secret set github` + `sbx secret set github-maven`), IntelliJ-MCP registration
(`sbx mcp add idea --url http://localhost:64615/stream --skip-ssrf-check`).

Start (PowerShell) — multiline, with `--static-mcp idea,k8s,docker` and a read-only host Maven cache
(no re-download of cached dependencies):

```powershell
sbx run docker.io/domboeckli/sbx-opencode:latest `
    --skills=off `
    --static-mcp idea,k8s,docker `
    . `
    "C:\development\maven-repo:ro"
```

> **Sandbox quirk:** before every `./mvnw` run `export npm_config_bin_links=false` (Spotless/prettier fails with
> EPERM in the mount). The read-only `C:\development\maven-repo:ro` mount lets Maven use the host cache.

## Credits

Many thanks to **John Thompson** ([@springframeworkguru](https://github.com/springframeworkguru), [springframework.guru](https://springframework.guru))
for his excellent Spring Framework / Spring Boot courses on Udemy.
