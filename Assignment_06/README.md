# Campus Equipment Stock Check

Software Engineering Assignment #06 · Islam Temirlan · Tuesday 16:00–19:00

Extract the archive to a folder before opening either version. Both use the same four fictional items and answer a read-only question about a requested quantity.

## Run the two versions

1. **Browser.** Open `code/index.html` in Chrome or another modern browser. Keep the two JavaScript files and the stylesheet next to the HTML file. Type `CAM` and `4`, then press **Check stock**. The result should read **Available. 4 left.** Change 4 to 9. The previous result clears. Press the button again to see **Short by 1.** There is no build step or account.
2. **Microsoft Access.** On a Windows computer with desktop Access, open `low_code/EquipmentStock.accdb`. Under **Queries**, double-click **Check stock**. Enter `CAM` in **Enter item code** and `4` in **Enter quantity**. The result opens in Datasheet View. Close the result tab and reopen the query for another request. Try `LGT` and `1` to see **Stock unavailable. Check with the desk.** The sample works with Office active content disabled.
3. **Inspect the low-code rules.** Right-click **03 Look up stock** and choose **Design View** to inspect the visual query grid. **02 Validate request** contains the text and quantity checks. **04 Calculate balance** computes the difference, and **Check stock** chooses the message.

## Screenshots and evidence

The `evidence` folder includes original application captures of the browser form, the pending-stock result, the Access datasheet and the Access query designer. To take matching screenshots, use `CAM / 4` in both versions. Keep the browser fields and result in the frame. In Access, show the **Check stock** query and its **Item**, **Quantity** and **Result** columns.

`tests/cases.json` is the original shared specification. The two `*-common-final.json` files contain the observed results. `browser-review-before.json` and `browser-review-final.json` contain the separate review probes. `access-first-run.txt` records the discarded four-row result. `security-inspection.txt` lists the source and dependency checks. The review prompts, triage and authoring roles appear in `review/AI-use.md`.

## Reproduce automated checks

Run the following from the extracted folder. The native tests require Windows PowerShell or PowerShell on Windows of the same bitness as the installed Microsoft Access Database Engine.

```powershell
.\tests\Run-AccessTests.ps1
.\tests\Inspect-Project.ps1
```

The browser test runner uses Node.js, Playwright 1.62.1 and Chrome. When Playwright is available to Node, run these commands. If needed, set `CHROME_PATH` to your installed Chrome executable. The application itself has no npm dependencies. `Inspect-Project.ps1` also uses Node to compare the web catalog with the CSV.

```text
node tests/browser.cjs common
node tests/browser.cjs review
node tests/browser.cjs review review/before
```

The Access database is ready to open. To rebuild the five saved queries and their sample tables from the CSV, choose an unused output filename. The script keeps any existing file intact.

```powershell
.\low_code\Build-Database.ps1 -Destination .\EquipmentStock-rebuilt.accdb
```

The application has no student records, authentication, network service or reservation function. Its result applies to the included catalog snapshot.
