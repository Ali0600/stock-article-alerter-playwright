from playwright.sync_api import sync_playwright
import smtplib
from email.message import EmailMessage
import os
import time

KEYWORD = os.environ['KEYWORD']
URL = os.environ['URL']
URL_SHORT = os.environ['URL_SHORT']
EMAIL_PASSWORD = os.environ['EMAIL_PASSWORD']
EMAIL_FROM = os.environ['EMAIL_FROM']
EMAIL_TO = os.environ['EMAIL_TO']


def send_email(subject, body):
    msg = EmailMessage()
    msg['Subject'] = subject
    msg['From'] = EMAIL_FROM
    msg['To'] = EMAIL_TO
    msg.set_content(body)

    with smtplib.SMTP_SSL('smtp.gmail.com', 465) as smtp:
        smtp.login(EMAIL_FROM, EMAIL_PASSWORD)
        smtp.send_message(msg)


def lambda_handler(event=None, context=None):
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(
                headless=True,
                args=[
                    '--no-sandbox',
                    '--disable-gpu',
                    '--disable-dev-shm-usage',
                    '--single-process',
                ]
            )
            ctx = browser.new_context(
                user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
            )
            page = ctx.new_page()
            page.goto(URL, wait_until='domcontentloaded', timeout=60000)

            # Wait for JS-rendered content to appear
            time.sleep(5)

            # Find the first article link that has visible title text
            links = page.query_selector_all('a[href*="/news/article"]')
            title = None
            link = None
            for el in links:
                text = el.inner_text().strip()
                if text:
                    href = el.get_attribute('href')
                    title = text.split('\n')[0]  # Take first line as title
                    link = URL_SHORT + href
                    break

            browser.close()

            if not title or not link:
                print("[ERROR] Could not find any article on the page.")
                return {"error": "No article found"}

            print(f"Title: {title}")
            print(f"Link: {link}")

            if KEYWORD.lower() in title.lower():
                print("Keyword found in title, sending email...")
                send_email(f"New Article Alert: {title}", f"Check out the article here: {link}")

            return {"title": title, "link": link}
    except Exception as e:
        print(f"[ERROR] Failed to get article info: {e}")
        send_email("Error in Article Alert", f"An error occurred: {e}")
        return {"error": str(e)}


def main():
    result = lambda_handler()
    print(result)


if __name__ == "__main__":
    main()
