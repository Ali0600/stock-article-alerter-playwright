# Use AWS Lambda Python base image
FROM public.ecr.aws/lambda/python:3.13

# Install system dependencies for Playwright
RUN dnf install -y \
    alsa-lib \
    atk \
    cups-libs \
    gtk3 \
    libXcomposite \
    libXdamage \
    libXrandr \
    mesa-libgbm \
    pango \
    xdg-utils \
    && dnf clean all

# Copy requirements and install Python dependencies
COPY requirements.txt ${LAMBDA_TASK_ROOT}
RUN pip install -r requirements.txt

# Install Playwright browsers to a fixed path
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/playwright
RUN playwright install chromium

# Copy function code
COPY article_alert_playwright.py ${LAMBDA_TASK_ROOT}

# Set the handler
CMD ["article_alert_playwright.lambda_handler"]
