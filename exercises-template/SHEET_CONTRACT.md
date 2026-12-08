# Sheet contract

Synced from lecture_service (`exercises-template/`); don't edit it in a lecture.

This file is the specification of an exercise sheet. Sections 1 to 6 state what a sheet contains and how it is written; section 7 states what the template then delivers. A construct that no rule allows is not supported, even if it happens to render today: if it causes a problem, the sheet is changed, not the template. `README.md` describes everything else: what each file is for, the steps of writing a sheet, the build and the setup of a lecture.

How to read the rules:

- Every rule is binding. "Should" marks a convention that an existing sheet may skip when following it would break published links (file names).
- Rules marked `[check]` are enforced by `make check`; the others are checked by reading the sheet and its outputs.
- The example sheet `_quarto/example/example.qmd` with its two notebooks shows the structure of a sheet with code; every new sheet starts from it (README: Writing a new sheet). Figures, tables and exercise files are written as the rules below say (F4–F7, G1, G2, TB4).

## 1. What a sheet is

A sheet is one file `exercises/<chapter>/<sheet>.qmd`. Every `.qmd` in a chapter folder is a sheet: it is built, checked and published. A lecture may instead keep each exercise of a sheet in an exercise file that the sheet includes (F7); it then does so for all its sheets, and its `AGENTS.md` says so. Three types are supported:

| Type | Notebooks | Solution blocks |
|---|---|---|
| Pen-and-paper sheet | none | one per subtask |
| Sheet with code (it shows code: handed out with a task or in a solution) | one R and one Python solution notebook | one per subtask |
| In-class sheet (`<sheet>` ends with `_ic_<n>`) | none, or, if it shows code, one R and one Python solution notebook | one per subtask, or none if the solutions are only discussed in the session |

Code that a sheet doesn't show, e.g. for the figures of a task, is not in notebooks but in scripts, in one language (F6); it doesn't make a sheet a sheet with code.

Not sheets: slides, exams, and pools of exercises to choose from. They stay outside the chapter folders.

## 2. Files

- **F1** The chapter folder is named like the chapter in the slides (e.g. `supervised-regression`) and contains a `Makefile` with the single line `include ../quarto.mk`.
- **F2** `<sheet>` should consist of lowercase letters, digits and underscores (`classification_2`, `boosting_ic_1`). It is unique in the lecture: the exercise PDFs of all chapters share `exercises-pdf/`.
- **F3** A sheet with code (section 1) has exactly two notebooks next to it, the solution notebooks `sol_<sheet>_R.ipynb` and `sol_<sheet>_py.ipynb` (older sheets may keep a shorter name, e.g. `sol_eval_1_R.ipynb` for `evaluation_1`). A pen-and-paper sheet has none. Students work from the sheet, which contains the code a task hands out (C7); the `sol_` notebooks hold the solution code, and the HTML links them (Y3). There are no further notebooks, such as starter notebooks for students to type into (I2ML: `ex_<sheet>_R.ipynb`, `ex_<sheet>_py.ipynb`). Why: such a notebook repeats the tasks, and `make notebooks` doesn't run it, so it goes out of date unnoticed. When a sheet with such notebooks is converted, each of them is first checked for code that its `sol_` notebook lacks (a stub, a cell that loads the data, a helper); that code is moved into the `sol_` notebook as code handed out with the task (C7, N4), and only then is the notebook deleted.
- **F4** Images are PNG files: those a script makes (F6) in `<chapter>/figure/`, hand-made ones (a drawing, a screenshot, an image from a paper) in `<chapter>/figure_man/`, together with their source (SVG, TikZ, draw.io), if any. Tables a script makes are Markdown files in `<chapter>/tables/`. Data files are in `exercises/data/`, together with the script that generated them, if any.
- **F5** The outputs are committed: `<sheet>.html` next to the sheet, and `<sheet>_ex.pdf` in `exercises-pdf/` in the lecture root, where the course website links it (`make all` moves it there). A PDF with solutions is not among them: the HTML prints one with its print options; `make solpdf` renders `<sheet>_all.pdf` on demand and `make check` to check the solutions, and git ignores it. The outputs are rendered from the committed files (sheet and its exercise files, notebooks, scripts and what they wrote), after every changed notebook and script was run again. The HTML and the `sol_` notebooks contain the solutions: in a public repository they are public as soon as they are committed.
- **F6** A figure or table that code makes and whose code the sheet doesn't show (G1, TB4) is made by a script in `<chapter>/rsrc/`: `<name>.R`, or `<name>.py` if the figure needs Python. The output of code the sheet shows (handed out with a task or solution code) comes from the notebooks (C1). Why: the render then runs no code, and every file in `figure/` and `tables/` can be made again. The code follows the lecture's general rules for code (its `AGENTS.md` or the rules it points to); where they say something else about where files go and how figures and tables are saved, this contract wins (G1, TB4). The script is named like the file it writes, `rsrc/<name>.R` → `figure/<name>.png` or `tables/<name>.md`; a script that writes several files gives them names that start with its own. It starts with the comment `# Used in: <sheet>.qmd` and a line on what it makes, then loads its packages and sets a seed if it draws random numbers. It runs with `rsrc/` as working directory (`Rscript <name>.R`, `python <name>.py`), reads data from `../../data/` and helpers that several chapters share from `../../_lecture/`, and writes its files at its end, creating `figure/` or `tables/` if missing (`create.dir = TRUE` in `ggsave()`, otherwise `dir.create()` or `os.makedirs(…, exist_ok=True)`). After a change it is run again, and what it wrote is committed with it. The packages it needs are listed in the lecture's environment file (N9).
- **F7** In a lecture with exercise files (section 1), each exercise of a sheet is a file `<chapter>/_exercises/<name>.qmd` (`<name>` as in F2) that belongs to this one sheet. The sheet holds the heading `## Exercise <N>: <Title>` and, directly below it at the beginning of the line, `{{< include _exercises/<name>.qmd >}}`; the file holds the rest of the exercise, from the group or bonus callout to its last solution block (section 3), and follows every rule of a sheet. Paths in it are written as seen from the sheet's folder (`figure/…`, `tables/…`, `sol_<sheet>_R.ipynb#…`), not from `_exercises/`: Quarto pastes the file into the sheet before it resolves them. The leading `_` keeps Quarto from rendering the folder on its own; `make` builds only the `.qmd` files of the chapter folder. A file is included by its sheet only; another sheet that needs the exercise gets a copy, since the file's embeds, figures and references ("as in Exercise 2") belong to its sheet.

## 3. Structure

A sheet consists of these components, in this order:

```text
---
title: "Exercise <N> -- <Topic>"
notebook-view: ...                    sheets with code
---

{{< include /_quarto/header.qmd >}}

libraries hint                        sheets with code
sheet preamble                        optional

## Exercise 1: <Title>
group or bonus callout                optional
learning goals callout
introduction                          optional
a) subtask                            or one task without a letter
   hint                               optional
code, image or included table         optional, in an .indent block
solution block
b) ...

## Exercise 2: <Title>
...
```

With exercise files (F7), each heading `## Exercise <N>: <Title>` is followed by `{{< include _exercises/<name>.qmd >}}`, and the components below the heading are in that file.

## 4. Rules for the sheet source

### 4.1 YAML header

- **Y1** The header contains only `title` and, if the sheet embeds notebooks, `notebook-view`. No `format:` block and no other keys: a sheet-level `format:` changes what `quarto render` builds. Options for all sheets of a lecture go into `_lecture.yml` (README: Setting up a lecture).
- **Y2** `title: "Exercise <N> -- <Topic>"`, with two hyphens; `<N>` is the number of the sheet as the lecture counts its sheets (in the course or per chapter). An in-class sheet uses the lecture's word for it instead of "Exercise", e.g. `"Live Session <N> -- <Topic>"`. The subtitle (course name) comes from `_lecture.yml`, not from the sheet.
- **Y3** `notebook-view` has one entry per embedded notebook, R first, each with `notebook`, `title` (`"Solutions for R"`, `"Solutions for Python"`) and `url`: the notebook's page on GitHub, `https://github.com/slds-lmu/<repo>/blob/<branch>/exercises/<chapter>/<notebook>` (`<branch>`: the lecture's default branch). `make new-sheet` fills them in. Why: the HTML lists every embedded notebook under "Notebooks". Without an entry, the link points to a generated `<notebook>-preview.html` that the self-contained HTML doesn't contain, so students get a dead link.

### 4.2 Top of the sheet

- **B1** The first line after the YAML header is `{{< include /_quarto/header.qmd >}}`, verbatim. It loads latex-math's macros for the HTML (the leading `/` is the project root, `exercises/`). Its only other includes are tables made by a script (TB4) and, in a lecture with exercise files, its exercises (F7).
- **B2** A sheet with code continues with the libraries hint, as in the example sheet: `::: {.hint label="Hint: Useful libraries"}` with a language tabset (C2) that embeds the cell `import` of both notebooks.
- **B3** A setting that holds for the whole sheet may follow as paragraphs, optionally with a bold title (`**Setting.**`).
- **B4** The sheet is written in English.

### 4.3 Exercises

- **E1** The only headings are `## Exercise <N>: <Title>`, numbered 1, 2, … in order: no `# <title>`, no numbered `## 1.1 …`, no horizontal rule `***`. A line `### <title>` occurs only as a tab title inside a tabset. A heading inside an exercise or solution is a paragraph that is a bold label without a period at its end, `**Procedure**`, `**Case 1:** $y = +1$`, so that the PDF keeps it with what follows (section 7).
- **E2** Directly after the heading comes the learning goals callout, `::: {.callout-note title="Learning goals" icon=false}`, with a numbered list (`1.`, `2.`) of 1 to 4 goals that each start with a verb ("Compute …", "Explain …").
- **E3** Between heading and learning goals there may be one `::: {.callout-tip icon=false title="…"}`: for an exercise meant for part of the students, with a title that says for whom (`title="The whole exercise is only for lecture group A!"`), or for a bonus exercise (`title="Bonus exercise"`, with one sentence on who it is for and whether it is discussed in the session). A single bonus subtask starts with `**Bonus:**` after its letter.
- **E4** After the learning goals: an optional introduction (setting, data, notation), then either subtasks or one task without a letter, followed by one solution block.
- **E5** Other callouts, mainly inside solutions: `callout-tip` for procedures and background, `callout-warning` for pitfalls, with the title as an attribute: `::: {.callout-tip title="Procedure"}`, not a heading line inside the callout. Optional background that is not a hint is a callout with `collapse="true"`; the PDF and the printout show it expanded.

### 4.4 Subtasks

- **T1** A subtask starts with `a)`, `b)`, … at the beginning of a line. The letters run on through the exercise, although solution blocks interrupt the list, and restart at `a)` in the next exercise and in each tab of an exercise written once per language. Write every letter: the outputs use the letters of the source. Steps numbered `(i)` or `1)` at the beginning of a line are subtasks and are written `a)`, `b)`.
- **T2** Everything that belongs to a subtask (further paragraphs, sub-items, tables written in the sheet, hints) is indented 3 spaces, aligned with the text after `a) `. Four or more spaces turn text into a code block. The exception is T3.
- **T3** An embed, an image or an included table (TB4) that belongs to a subtask stands in a `::: {.indent}` block. The block starts at the beginning of the line, directly after the subtask's text, and whatever of the subtask follows it goes into the same block, not indented. Why: Quarto pastes the cells of an embed and the lines of an include into the Markdown without the shortcode's indentation, so an indented embed or include ends the subtask and breaks a tabset around it; and a figure inside a list item can push a whole exercise to the next page of the PDF. Code, images and tables of the introduction (before `a)`) need no block.
- **T4** Sub-items are a nested list `(i)`, `(ii)`, … or `-` bullets, indented 3 spaces. They have no solution blocks of their own (S6).
- **T5** Text between two subtasks (new data, a new assumption) starts at the beginning of the line.
- **T6** Text that leads into the block after it (code, figure, table, list) ends with a colon: `Get the data:`, not `Get data`; `The fitted model is:`, not `The fitted model is`. The PDF keeps such text on the page of the block (section 7); without the colon a page break may separate them.

### 4.5 Hints

- **H1** A hint is `::: {.hint}` … `:::`, with a blank line before the opening fence, not `*Hint:* …` in the text. Inside a subtask it is indented 3 spaces; a hint for the whole exercise starts at the beginning of the line, directly before `a)`.
- **H2** Only the libraries hint (B2) has a `label`. A hint that differs per language holds an R/Python tabset (C2).
- **H3** A hint doesn't give away the solution: it is printed in `_ex.pdf`.

### 4.6 Solutions

- **S1** Every subtask is followed by exactly one `::: {.sol}` … `:::` block, after the subtask's hint and `.indent` block, starting at the beginning of the line. An exercise with one task has one block after the task. In-class sheets: section 1. Not `.solution`: Quarto reserves that class for proofs and would print the block in `_ex.pdf` too; the render stops on it. The solutions are part of the sheet (or of its exercise files, F7): there is no separate solution file and no switch in the sheet that shows or hides them. `_ex.pdf` and `_all.pdf` are built from the same file (section 7).
- **S2** All solution content is inside these blocks: anything outside them appears in `_ex.pdf`. Text that several subtasks need goes into the solution of the first of them; later solutions refer to it ("as in a)").
- **S3** Lines inside the block are not indented (the block indents itself); 4 leading spaces would turn them into a code block.
- **S4** There is no other way to mark or hide a solution or hint: no `.solution` class, no `content-visible` / `content-hidden` with `when-profile`, no `<details>` around them.
- **S5** An optional extra inside a solution (an alternative derivation, an illustration) is a `<details>` with `<summary>**<descriptive title>**</summary>`. This is the only raw HTML in a sheet.
- **S6** Sub-items are answered in the solution block of their subtask, in order and with their labels: as a list (`(i) …`, `(ii) …`) if every answer is one paragraph, otherwise as paragraphs that start with a bold label (`**(i)** …`), because math, figures and embeds after an answer would have to be indented into the list item, and embeds can't be.
- **S7** Text that holds for both languages (derivations, interpretation) appears once, outside the tabs; the tabs hold only code and language-specific remarks.

### 4.7 Code

- **C1** All code a sheet shows comes from its notebooks (README: design decision), embedded as `{{< embed <notebook>.ipynb#<label> echo=true >}}`, with no other option: other options, e.g. `eval=false`, have no effect. To show only the code of a cell, the cell gets `#| output: false`. Without `echo=true` only the output is shown: this is for printed output of code the students needn't see (e.g. a model summary to interpret), which is embedded, not pasted as an image (figures and tables: F6).
- **C2** An embed with `echo=true` stands in a language tabset: `::: {.panel-tabset group="language"}` with exactly two tabs, `### R` first, then `### Python`. Every task that asks for code has both tabs; a remark about one language only stands outside a tabset. Why: the group switches all tabsets of the page together and is remembered for the next sheet, and the print options find the R and Python tabs by these exact titles.
- **C3** Any other tabset (e.g. "Quick solution" / "Detailed solution") has no `group`.
- **C4** A tab title that follows a line of text has a blank line before it; otherwise Pandoc reads it as text of the paragraph, and the render stops. Below an embed or the opening `:::`, none is needed.
- **C5** Two embeds don't follow each other directly (the render fails): a line of text between them says what the next cell does.
- **C6** No code chunks, neither `{r}` nor `{python}`: code is in the notebooks (C1) or in scripts (F6). Code that can't run (a skeleton with placeholders, e.g. `<learner>$param_set$values$<hyperparameter> <- …`) is a fenced block (```` ```r ````, ```` ```python ````) in the tabset, where an embed would be.
- **C7** Code handed out with a task is outside the solution block (T3). Its output appears in `_ex.pdf`: if that would give away the solution, the notebook cell has `#| output: false`. Hand out only the code the task needs (e.g. the stubs of the functions to write), not whole skeleton files or starter notebooks (F3). A stub fails only when it is called (`stop("to do")`, `raise NotImplementedError` in its body).
- **C8** A task that names a tool names it for both languages: "with `CVXR` (R) / `cvxpy` (Python)".
- **C9** Nothing is executed at render: an embed shows the code and output saved in the notebook, and only what a cell prints and returns, not its messages and warnings (stderr). A solution prints what it needs to show.

### 4.8 Figures

- **G1** A figure that a script makes (F6) is saved at the size it is shown, at 192 dpi like the notebooks' figures: R `ggsave("../figure/<name>.png", width = <w>, height = <h>, dpi = 192, create.dir = TRUE)` (base R: `png(…, width = <w>, height = <h>, units = "in", res = 192)`), Python `plt.savefig("../figure/<name>.png", dpi = 192)` with `figsize=(<w>, <h>)`. The default is 5 × 3.5 inches, as in the notebooks (N2), and at most 6 inches wide (a solution or `.indent` block is 16 cm). The sheet shows it at that width, `![<caption, may be empty>](figure/<name>.png){width=<w>in}`. Why: a figure scaled to a percentage of the page gets text of a different size in every figure; shown at its own size, its text has the size the script set, in the HTML and the PDF.
- **G2** A hand-made image is `![<caption, may be empty>](figure_man/<name>.png){width=<p>%}`; one taken from a paper or a website names its source in the caption. Browsers don't show PDF images: a PDF figure is converted to PNG (`pdftoppm -png -r 200 -singlefile <name>.pdf <name>`).
- **G3** Figures side by side use `::: {layout-ncol=<n>}` (or a `layout-nrow` grid), not `::: {.columns}`, which the PDF stacks. No `fig-pos`: figures stay where they are written.
- **G4** A figure from a notebook has the size of the notebook's `setup` cell (N8).

### 4.9 Tables

- **TB1** Tables are pipe tables with one line per row. Math in cells is fine. A `|` in a cell is written `\|` in text and `\vert`, `\mid` or `\lvert … \rvert` in math (there `\|` is the norm ‖). Tables side by side use a layout block, as figures do (G3).
- **TB2** `[check]` A table fits the text width of the PDF with every cell on one line: the template sets no column widths, so cells don't wrap. Longer text belongs outside the table.
- **TB3** The sheets have no space for answers: no empty lines (`\lz`) and no fill-in tables with tall rows.
- **TB4** A table that code computes is written by its script (F6) as a pipe table to `tables/<name>.md`, with as many digits as the task needs: R `knitr::kable(<df>, format = "pipe", digits = 3)`, Python `<df>.to_markdown(index=False, floatfmt=".3f")` (needs the package `tabulate`). The file holds only the table. The sheet shows it with `{{< include tables/<name>.md >}}` on a line of its own, inside a subtask in an `.indent` block (T3). It is not pasted into the sheet: a pasted table doesn't change when the script does. Tables written by hand stay in the sheet (TB1).

### 4.10 Math

- **M1** Inline math is `$…$`. Displayed math is `$$ … $$` or an amsmath environment (`align*`, `gather*`, …), not `\[ … \]`. It starts on a line of its own, directly below the text it continues, without a blank line before it, as in LaTeX; text that continues the sentence follows directly below it:

  ```markdown
  The empirical risk is
  $$
  \riske(\thetav) = \sumin \Lxyit
  $$
  where $L$ is the L2 loss.
  ```

  The formula is then part of the paragraph, and the PDF keeps it with the line before it (section 7). After a blank line it starts a new paragraph: the PDF sets more space above it and may break the page between the text and the formula.
- **M2** Formulas use the commands of amsmath and amssymb, the macros defined in `latex-math/combined.qmd` (the same as in the slides: `\xv`, `\risk`, `\Np`, …), and `\bm` and `\mathds`, which `header.qmd` maps to `\boldsymbol` and `\mathbb`. Before using a macro, check that `combined.qmd` defines it; otherwise write it out (`\mathcal{N}`). No `\newcommand` in a sheet, no commands of other packages (`\scalebox`, `\coloneqq`, `\mathclap`, `\intertext`, `\vspace`, `\emph` in a formula; `:=` instead of `\coloneqq`), and no macros built on `\ifthenelse` (latex-math's `\pert`), which work neither in the HTML nor in the PDF. Why: MathJax, which shows the formulas of the HTML, knows no other packages and shows such a command as red raw TeX. The render of the HTML stops on the common ones and names the replacement.
- **M3** `[check]` A displayed formula fits the text width of the PDF: 17 cm, inside a solution or `.indent` block 16 cm. A wider one is split at a relation (`\\` before `=` or `\leq`, aligned with `&`). Inline formulas and inline code can't be broken by LaTeX, so a long one (e.g. `GaussianProcessRegressor`) runs into the margin when it falls at the end of a line: it is written as a displayed formula, shortened, or given a line of its own (e.g. a list item: "- Python: `GaussianProcessRegressor` from …"). (In the HTML, a wide formula is fitted automatically: section 7.)
- **M4** `\tag{…}` holds only an equation number of at most 4 characters (`\tag{1}`, `\tag{*}`). The reason for a step follows it in the same row, `&= … \quad \text{(normalized weights)}`, or, if the row gets too wide (M3), stands in a sentence after the formula. Why: MathJax reserves the width of a tag on both sides of the formula, so a tag with text pushes the formula into the margin of the HTML.
- **M5** A macro that is the argument of an accent is put in braces, `\hat{\thetav}`, not `\hat\thetav` (Pandoc expands the macro, and LaTeX then fails with "Extra }"); or latex-math's own macro is used (`\thetavh`). No line of an environment ends with a control space `\ ` (Pandoc then breaks the PDF and the HTML shows raw LaTeX); `\quad` instead. An indicator is `\I`, not `\mathds{1}`: the PDF fonts have no double-struck digits.
- **M6** No `\label`, `\ref` or `\eqref`. A sheet refers in words ("the model from a)") or with Quarto's cross-references, which work in HTML and PDF: `{#eq-<name>}` after a `$$…$$` formula, `#fig-<name>` in the attributes of an image with a caption (`![<caption>](figure/<name>.png){#fig-<name> width=5in}`), and `@eq-<name>`, `@fig-<name>` in the text.

### 4.11 Everything else

- **L1** Every opening fence `::: {…}` has a blank line before it (below a tab title or another fence none is needed): otherwise Pandoc reads it as text of the paragraph above, and a solution would be printed in `_ex.pdf`; the render stops on such a fence. The only block types are `.sol`, `.hint`, `.indent`, `.panel-tabset`, `.callout-note` (learning goals), `.callout-tip`, `.callout-warning`, `.proof` and layout blocks (G3, TB1), whose cells may be plain blocks `::: {}` (e.g. a label and its table). `.content-visible` / `.content-hidden` occur only with `when-format`, for a variant of the same content in the HTML or the PDF.
- **L2** No raw LaTeX outside formulas, since the HTML drops it: no `{=latex}` blocks, `\vspace`, `\newpage`, `\noindent`, `\hfill`, `\\`, `\needspace`, `\textbf`, `\textit`, `\texttt`, `\emph` (in text `**x**`, `*x*` and `` `x` ``; inside a formula `\textbf`, `\textit` and `\texttt` are fine). No raw HTML except S5.
- **L3** The only shortcodes are `include` (B1, TB4, F7), `embed` (C1) and `{{< pagebreak >}}` between two blocks at the beginning of the line, if the PDF needs a page break.
- **L4** Links are `[text](url)`; a data file is linked as `https://github.com/slds-lmu/<repo>/blob/<branch>/exercises/data/<file>`. Footnotes are `^[text]`.

## 5. Rules for the notebooks

- **N1** The R notebook declares the kernel `ir`, the Python notebook `python3` ("Python 3 (ipykernel)"), no other names. Scripts that rewrite the kernels of all notebooks (e.g. for a learning platform) don't belong in the repo.
- **N2** The first code cell is labeled `import` and loads the libraries (the libraries hint shows it). The second is the `setup` cell of the example notebooks, never embedded. It makes R print its output as plain text (as R prints it, `6` rather than `5.9999999999949`), gives figures the same size, font size and resolution in both languages (5 × 3.5 inches; R also records base R figures at that size, otherwise `legend()` and `text()` overlap), and sets Python's figures to constrained layout without cropping. Further settings (seed, threads, display options) are added to it, not to `import`.
- **N3** Every embedded cell starts with `#| label: <label>` (`# | label:`, as black or ruff write it, works as well). Labels consist of lowercase letters, digits and hyphens and are unique in the notebook. An R cell and the Python cell that does the same have the same label.
- **N4** Per exercise a Markdown cell `## Solution <N>: <Title>`, followed by the cells of the exercise in the order of the sheet: code handed out with a task, cells whose output a task shows without their code (C1), and solution code.
- **N5** The notebook runs top to bottom without an error (`make notebooks`, which `make check` doesn't run) and is saved with its outputs: every embedded cell shows the output of that run. Code that fails on purpose is wrapped in `try()` or `try` / `except`; a stub fails only when it is called.
- **N6** `[check]` No output that is only HTML or JavaScript (widgets, `IPython.display.HTML`, R's `display_html()`): the PDF prints a placeholder instead. Use a static plot (for LIME `exp.as_pyplot_figure()`).
- **N7** Data are read from `../data/<file>` or come from a package (e.g. mlr3's `tsk("bike_sharing")`). A notebook that draws random numbers sets a seed, in the `setup` cell or in the cell that draws if the sheet should show it. R and Python draw different numbers even with the same seed, so both use the same data set and settings (sample sizes, grids, hyperparameters), and the solution text doesn't depend on exact random values; where it would, the data are stored in `exercises/data/` and read in both languages.
- **N8** A figure that needs another size than the `setup` cell's (e.g. a tall graph) gets an unlabeled cell right before it that sets the size and one after it that sets it back, in both notebooks: R `options(repr.plot.width = w, repr.plot.height = h); grDevices::pdf.options(width = w, height = h)`, Python `plt.rcParams["figure.figsize"] = (w, h)`. A plotting function that sets its own size (e.g. shap's) gets it passed, e.g. `plt.gcf().set_size_inches(5, 3.5)` before `plt.show()`.
- **N9** Packages the notebooks need beyond the toolchain (e.g. CVXR, cvxpy, shap) are listed in the lecture's environment file.

## 6. When a sheet conforms

1. Its notebooks ran with `make notebooks` and its scripts ran after their last change (N5, F6), and `make check` passes for its chapter (what it checks: README, Outputs and build).
2. A person has read the exercise PDF and the HTML (the toolbar there, one solution opened, the language switched, no formula shown as red raw TeX, the print preview with solutions) and found the other rules kept.

## 7. What the template guarantees

For a sheet that conforms, the template delivers:

- **`<sheet>.html`**, one self-contained file, for the screen (exercise session and self-study):
  - Hints and solutions are collapsed and framed like the callouts (solutions blue, hints amber). "Show All Solutions" opens or closes every solution, with everything nested in it.
  - R and Python tabs: choosing a language in one tabset switches every tabset of the page, and the browser remembers the choice for the next sheet.
  - "Print…" opens the print options Hints, Solutions, R, Python (each only if the sheet has it). Checked hints and solutions are printed expanded, checked languages one after the other (labeled if both), other tabsets with all their tabs; everything unchecked is left out, whatever is open on screen. The choice also applies to the browser's own print command and is remembered (all checked by default); the button names what is left out, e.g. "Print… (no Python)".
  - A table of contents, and a "Notebooks" list linking to the sheet's notebooks on GitHub (Y3).
  - Formulas need internet: MathJax loads from jsDelivr. A displayed formula wider than the text column is drawn smaller to fit or, if much wider, broken across lines; on a phone it scrolls sideways.
- **`<sheet>_ex.pdf`**, in `exercises-pdf/`: tasks and hints. Solution blocks are removed from it, not hidden.
- **`<sheet>_all.pdf`**, on demand (F5): tasks, hints and solutions, both languages one after the other.

The PDFs look like the HTML printed from the browser: A4, sans-serif text at 10pt, 2 cm margins, callouts in the HTML's colours; a solution is indented under its label "Solution" (the browser's printout also draws a line on its left). In them, the template guarantees these page breaks, and no others:

1. Code of any length breaks across pages, and long code lines are wrapped.
2. A figure stays where it is written.
3. An exercise heading stays with its learning goals.
4. The labels "Solution" and "Hint" and a tab title stay with the first lines of their content.
5. A code block doesn't start in the last lines of a page.
6. A table of up to 10 rows is not split.
7. Text that ends with a colon (T6) and a bold label (E1) stay with the start of the block after them; a subtask stays with its hint, with the start of its sub-items (T4) and with the start of its `.indent` block.
8. A displayed formula stays with the line before it in its paragraph (M1).
9. No line of a paragraph stands alone at the top or the bottom of a page.

Everything else may be separated by a page break. A sheet doesn't rely on more and doesn't work around it with raw LaTeX; `{{< pagebreak >}}` (L3) is the only manual tool. Printing the HTML from the browser keeps 3, 7 (for text ending with a colon) and 8 as well, and of 4 the tab titles: there, the label "Solution" or "Hint" can stand alone at the bottom of a page.
