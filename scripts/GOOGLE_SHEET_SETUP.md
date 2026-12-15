# Private Google Sheet Cookie Pool Setup

Each row in your private Google Sheet is kept completely isolated so accounts never conflict.

## 1. Create the Google Sheet
- Keep the sheet **Restricted / Private** (do NOT make the sheet public).
- Row 1 headers:
  - `A1`: `Account`
  - `B1`: `YouTube Cookies`
  - `C1`: `Status` (`ACTIVE` or `PAUSED`)
- Paste each Gmail account's `.youtube.com` Netscape cookies into Column B on its own row (`B2`, `B3`, `B4`, ...).
  *(Tip: Export from an Incognito window and close the Incognito window immediately so Chrome never rotates the cookie.)*

## 2. Add Apps Script
1. In Google Sheets, click **Extensions -> Apps Script**.
2. Paste the code from `scripts/google_sheet_apps_script.gs`.
3. Replace `CHANGE_THIS_TO_A_STRONG_SECRET_KEY` with your own secret password.
4. Click **Deploy -> New deployment -> Web app**:
   - **Execute as:** Me
   - **Who has access:** Anyone
5. Copy the generated **Web app URL** (`https://script.google.com/macros/s/.../exec`).

## 3. Connect to Hugging Face Space
In `https://huggingface.co/spaces/Shakir20072007/linktovideodownloader/settings` -> **Variables and secrets**, add:
- `SHEET_COOKIES_URL` = your Web app URL
- `SHEET_COOKIES_KEY` = your `SECRET_KEY`
