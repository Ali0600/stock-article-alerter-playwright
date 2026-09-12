# stock-article-alerter-playwright

An AWS Lambda function that checks one news page for a keyword and emails you when it finds it.

The function opens a web page with Playwright (a browser automation library) driving headless Chromium (Chrome with no window). It waits for the page's JavaScript to render. Then it finds the first article link with visible text (an `<a>` whose `href` contains `/news/article`) and reads its title. If the title contains your keyword, it emails you the title and link over Gmail. If anything goes wrong, it emails you the error instead. The code ships as a Docker image built on the AWS Lambda Python base image. `deploy.ps1` pushes that image to ECR (Amazon's container registry) and points the Lambda function at it.

## Run it

The script reads 6 environment variables and stops at import if any is missing:

| Variable | What it is |
|---|---|
| `KEYWORD` | the word to look for in the article title (case-insensitive) |
| `URL` | the news page to open |
| `URL_SHORT` | the site's base URL, put in front of the article's relative link |
| `EMAIL_FROM` | the Gmail address that sends the alert |
| `EMAIL_PASSWORD` | that account's password (use a Gmail app password) |
| `EMAIL_TO` | where the alert goes |

Run it on your machine:

```bash
pip install -r requirements.txt
playwright install chromium
python article_alert_playwright.py
```

Build and deploy to AWS (PowerShell; you need Docker and an AWS CLI that is logged in):

```powershell
$env:AWS_ACCOUNT_ID = "your-account-id"              # required
$env:AWS_REGION = "us-east-1"                        # optional, default us-east-1
$env:ECR_REPO_NAME = "article-alerter"               # optional, default article-alerter
$env:LAMBDA_FUNCTION_NAME = "stock-article-alerter"  # optional, default stock-article-alerter
.\deploy.ps1
```

The script builds the image for `linux/amd64`, tags it, logs in to ECR and pushes it. It then updates the Lambda function's image and waits until the update is done. Finally it invokes the function once and prints the result from `out.json`. It stops if the build, the login or the push fails.

The ECR repository, the Lambda function, its IAM role, its environment variables and any schedule that triggers it are set up outside this repo. `deploy.ps1` only updates the function's code.

## Layout

- `article_alert_playwright.py` — the function. `lambda_handler` is the Lambda entry point; `main()` runs it locally.
- `Dockerfile` — starts from `public.ecr.aws/lambda/python:3.13`, installs the system libraries Chromium needs, installs Playwright and Chromium into `/opt/playwright`, and sets the handler.
- `deploy.ps1` — build, push and update script for Windows PowerShell.
- `requirements.txt` — one dependency: `playwright`.

## Experience Gained

- Ran headless Chromium inside AWS Lambda from a container image, adding 10 system libraries to the Python 3.13 Lambda base image and pinning the browser to a fixed path.
- Wrote a 7-step PowerShell deploy (build, tag, ECR login, push, update function code, wait, invoke) that stops on a failed build, login or push.
- Set a 60-second page-load timeout and a 5-second render wait, and routed both keyword hits and errors to email so a failure cannot go unnoticed.
