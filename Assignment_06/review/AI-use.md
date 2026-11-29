# AI use and read-only review

**Project:** Campus Equipment Stock Check, Software Engineering Assignment #06  
**Student:** Islam Temirlan · Tuesday 16:00–19:00  
**Assistant and date:** OpenAI ChatGPT (Codex), 29 November 2026, Kazakhstan local date.

The student supplied the assignment, requested both implementations and screenshot guidance, and identified the class group. Codex drafted the feature contract, wrote the implementations, prepared evidence and drafted the report. A separate read-only Codex review inspected the frozen web version. Human implementation edits and independent student sign-off are not asserted in this record.

| Request or review prompt | Output used | Problem or decision | Verification |
|---|---|---|---|
| Complete Assignment #06 and explain where screenshots are needed. | Fictional catalog, local browser app, native Access query chain and common fixtures. | Use a real query engine and the same inputs, output wording and read-only rule on both platforms. | Four catalog rows, 14 frozen cases and two observed-output files. |
| Review the frozen code without editing. Cover correctness, security, maintainability, testing and failure handling. Give at least five candidates with code locations and benign checks. Treat ordinary ASCII spaces as the only removable whitespace. | Seven findings below. | Keep a claim only when the source or an execution supports it. | `before/`, both browser review logs, the native extra checks and the security inventory. |
| Investigate the candidate findings and rerun the shared and supplementary checks. | Three web fixes, a separate regression suite and one correction to the native lookup. | Preserve the original 14 cases. Require exactly one Access row for a pass. | First Access transcript, corrected DAO output, browser captures and native Access datasheet. |

## Findings and dispositions

Line numbers below refer to the immutable files in `review/before/` unless stated otherwise.

| ID | Classification | Evidence and disposition |
|---|---|---|
| R1 | Confirmed and fixed | `interface.js:21–25` wrote the result only on submit. After CAM/4, editing to 9 left the green answer visible. The final input listener invalidates both field edits. |
| R2 | Confirmed and fixed | `stock.js:11,16–19` used broad trimming and uppercasing. Tabs and nonbreaking spaces around 4 were accepted, and a dotless i in MIC matched a listed code. The final validator explicitly accepts ordinary spaces and ASCII letters/digits. |
| R3 | Confirmed and fixed | The initial `index.html` button was active before scripts ran. With JavaScript disabled, the form gave no usable explanation. The final HTML contains a fallback and a disabled button. The initialized renderer enables submission. |
| R4 | Confirmed and addressed | All rows in `tests/cases.json` describe submitted requests. That file could not detect a stale answer after an edit or wrong handling of nonbreaking spaces. A separate browser suite checks both without changing the original cases. |
| R5 | Plausible for future updates | The web catalog at `stock.js:3–8` and the packaged database each contain a copy of the baseline. All four items matched when inspected. Updating only one copy could cause drift. |
| R6 | Unsupported | `interface.js:13,17,25` uses `textContent` for displayed text. The inert item label `<camera>` produced the ordinary unknown-item message. This check is scoped to the observed path. |
| R7 | Unsupported | `stock.js:26–34` computes a local balance. T01 and T14 returned the same answer, and the catalog snapshot matched before and after the run. |

**Separate Access defect.** The initial lookup joined a parameter-derived column to the stock table. A native run for LGT/1 returned four rows and offered the camera balance first. The corrected lookup filters the equipment table by the bound item code, aggregates that one item and combines two one-row results. All 14 final cases returned exactly one row.
