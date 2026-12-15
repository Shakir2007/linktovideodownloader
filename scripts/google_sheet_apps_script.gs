/**
 * Google Apps Script for Private YouTube Cookie Pool (Zero Conflict)
 *
 * Sheet Columns (Row 1 = Header):
 *   A: Label / Gmail (e.g. account1@gmail.com)
 *   B: Netscape YouTube Cookies (pasted text)
 *   C: Status (ACTIVE or PAUSED)
 *
 * Deploy -> New deployment -> Web app:
 *   Execute as: Me
 *   Who has access: Anyone (protected by SECRET_KEY below)
 */

const SECRET_KEY = "CHANGE_THIS_TO_A_STRONG_SECRET_KEY";

function doGet(e) {
  const key = (e && e.parameter && e.parameter.key) ? String(e.parameter.key) : "";
  if (!SECRET_KEY || key !== SECRET_KEY) {
    return ContentService
      .createTextOutput(JSON.stringify({ error: "Unauthorized" }))
      .setMimeType(ContentService.MimeType.JSON);
  }

  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheets()[0];
  const rows = sheet.getDataRange().getValues();
  const cookies = [];

  for (let i = 1; i < rows.length; i++) {
    const cookieText = String(rows[i][1] || "").trim();
    const status = String(rows[i][2] || "ACTIVE").trim().toUpperCase();
    if (cookieText && status !== "PAUSED") {
      cookies.push(cookieText);
    }
  }

  return ContentService
    .createTextOutput(JSON.stringify({ cookies: cookies }))
    .setMimeType(ContentService.MimeType.JSON);
}
