# Deploy script - Build, push to ECR, and update Lambda
# Set these environment variables or pass them before running:
#   $env:AWS_ACCOUNT_ID = "your-account-id"
#   $env:AWS_REGION = "us-east-1"
#   $env:ECR_REPO_NAME = "article-alerter"
#   $env:LAMBDA_FUNCTION_NAME = "stock-article-alerter"

$ACCOUNT_ID = $env:AWS_ACCOUNT_ID
$REGION = if ($env:AWS_REGION) { $env:AWS_REGION } else { "us-east-1" }
$REPO_NAME = if ($env:ECR_REPO_NAME) { $env:ECR_REPO_NAME } else { "article-alerter" }
$FUNCTION_NAME = if ($env:LAMBDA_FUNCTION_NAME) { $env:LAMBDA_FUNCTION_NAME } else { "stock-article-alerter" }

if (-not $ACCOUNT_ID) {
    Write-Host "Error: Set `$env:AWS_ACCOUNT_ID first" -ForegroundColor Red
    exit 1
}

$ECR_URI = "${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com/${REPO_NAME}"

Write-Host "Building Docker image..." -ForegroundColor Cyan
docker build --platform linux/amd64 --provenance=false -t $REPO_NAME .
if ($LASTEXITCODE -ne 0) { Write-Host "Build failed!" -ForegroundColor Red; exit 1 }

Write-Host "Tagging image..." -ForegroundColor Cyan
docker tag "${REPO_NAME}:latest" "${ECR_URI}:latest"

Write-Host "Logging into ECR..." -ForegroundColor Cyan
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
if ($LASTEXITCODE -ne 0) { Write-Host "ECR login failed!" -ForegroundColor Red; exit 1 }

Write-Host "Pushing image to ECR..." -ForegroundColor Cyan
docker push "${ECR_URI}:latest"
if ($LASTEXITCODE -ne 0) { Write-Host "Push failed!" -ForegroundColor Red; exit 1 }

Write-Host "Updating Lambda function..." -ForegroundColor Cyan
aws lambda update-function-code --function-name $FUNCTION_NAME --image-uri "${ECR_URI}:latest"

Write-Host "Waiting for Lambda to be ready..." -ForegroundColor Cyan
aws lambda wait function-updated --function-name $FUNCTION_NAME

Write-Host "Invoking Lambda..." -ForegroundColor Cyan
aws lambda invoke --function-name $FUNCTION_NAME out.json
type out.json

Write-Host "`nDeploy complete!" -ForegroundColor Green
