# Import and review an existing CV

From Home, choose **Import & review a CV**, then **Choose CV file**. Use a fictional CV for testing.

- Accepted: PDF with selectable text, Word (.docx), and UTF-8 text (.txt), up to 8 MB. PDFs are limited to 20 pages; text is limited to 32,000 characters. PDF extraction uses PDFKit on iOS and the built-in PDF reader on Android 15 or later. On older Android, use Word, text, or paste. Scanned PDFs, protected PDFs, and old binary .doc files aren’t read.
- Review the extracted text against the source, especially for multi-column PDFs. The app edits a text copy, not the document design. It does not overwrite the source file.
- **Check CV on this device** flags missing contact text, unclear section headings, long passages, backwards year ranges and common spelling errors. Pick individual spelling edits and copy the resulting text. Checks don’t guarantee how any employer or screening system will respond.
- AI remains disabled in the default build. When enabled for a signed-in test, the user must confirm the exact text to send; the app does not send the source document. Test AI calls with fictional CVs before enabling the service.
- A complete smoke test: import a fictional CV containing “Acheived” in a sentence, run the device check, accept that spelling edit, verify a declined edit stays unchanged, and verify the original file still opens as before. Repeat with a Word document and verify a scanned PDF shows a useful error instead of sending placeholder text.
