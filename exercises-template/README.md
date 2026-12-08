# Exercise sheets (Quarto template)

This folder is the shared setup of the exercise sheets of the SLDS lectures, copied into a lecture's `exercises/` folder. One `.qmd` per sheet produces an interactive HTML with the solutions, for the screen, and an exercise PDF without them, the handout the course website links. The R and Python code the sheet shows lives in one Jupyter notebook per language and is embedded into the sheet; figures and tables whose code it doesn't show come from scripts ([design decision](#design-decision-code-lives-in-notebooks)).

The rules of a sheet, and what the HTML and the PDFs then do, are in [`SHEET_CONTRACT.md`](SHEET_CONTRACT.md). This file covers the rest: what each file is for, the steps of writing a sheet, the notebooks' tooling, the build and the setup of a lecture. Each topic is described in one of the two only.

- **Writing a sheet:** [Writing a new sheet](#writing-a-new-sheet).
- **Setting up a lecture or converting its sheets:** the skill `slds-lecture-exercise-rollout` in lecture_service (`exercises-template/skills/`), which also works with only the lecture repo, this template and the skill file. The setup alone, by hand: [Setting up a lecture](#setting-up-a-lecture).
- **Changing the template:** only in lecture_service (`exercises-template/`), never in a lecture's copy, which `make update` overwrites. The comments in the files explain the details. The contract fixes what the template supports: a sheet that doesn't fit is changed, not the template.
- **See it live (I2ML):** CART sheet as [HTML](https://html-preview.github.io/?url=https://raw.githubusercontent.com/slds-lmu/lecture_i2ml/refs/heads/master/exercises/trees/trees.html), [exercise PDF](https://github.com/slds-lmu/lecture_i2ml/blob/master/exercises-pdf/trees_ex.pdf) and [source](https://github.com/slds-lmu/lecture_i2ml/blob/master/exercises/trees/trees.qmd).
- **Open points** (infrastructure) are collected in the lecture_service wiki, page [Exercises](https://github.com/slds-lmu/lecture_service/wiki/Exercises#open-points). The template was generalized from I2ML's `EXERCISE_SPEC.md` (branch `optimize_html`, commit `48c2fe43`), which stays authoritative for I2ML until it switches to the template; the differences are listed in the wiki, page [Exercises](https://github.com/slds-lmu/lecture_service/wiki/Exercises#i2ml).

## Files and ownership

**Template files.** `make update` replaces them in a lecture; change them only in lecture_service.

| File | What it is for |
|---|---|
| `SHEET_CONTRACT.md` | The rules of a sheet and what the template guarantees for a sheet that keeps them, including what the HTML and the PDFs do. A file of its own because it is binding and is read in full before a sheet is written, reviewed or converted; error messages and comments cite its rule IDs (T6, M4, …). |
| `README.md` | This file: everything about the template that isn't a rule of a sheet. Looked up when needed. |
| `_quarto.yml` | The Quarto project of all sheets: HTML and PDF formats, the profiles `solution` and `exercise`, theme, filters, the fixed MathJax version. Merges in the lecture's `_lecture.yml`. |
| `Makefile` | Targets for all sheets, run in `exercises/`: `all`, `new-sheet`, `check`, `update` ([targets](#outputs-and-build)). |
| `quarto.mk` | Targets of one chapter: render, run the notebooks, clean. Each chapter's `Makefile` is the single line `include ../quarto.mk`, so `make` works in every chapter folder while the targets stay in the template. |
| `.gitignore` | Keeps what a failed render leaves behind and the PDFs in chapter folders out of git; re-includes `_quarto/*.tex`, which the lectures' root `.gitignore` ignores. |
| `pr-exercise-check.yaml` | The CI workflow: runs `make check` on pull requests that change `exercises/` or `latex-math/` and uploads the rendered files. Installed as `.github/workflows/pr-exercise-check.yaml` in the lecture root. |
| `_quarto/header.qmd` | Included by the first line of every sheet (contract B1): latex-math's macros for the formulas. |
| `_quarto/filters.lua` | Implements the block types: `.sol` and `.hint` become collapsible blocks in the HTML and labeled blocks in the PDF (solutions indented), `.indent` an indented block. Removes the solutions in the `exercise` profile, keeps together in the PDF what the contract's section 7 promises, and stops the render on mistakes a sheet can make (a fence or a `#` line inside a paragraph, a `.solution` block, a formula command MathJax doesn't know). |
| `_quarto/toolbar.html` | The HTML's toolbar: "Show All Solutions" and "Print…" with the print options. |
| `_quarto/theme.scss` | CSS of the HTML: frames of solutions and hints, wide formulas, the toolbar, printing from the browser. |
| `_quarto/mathjax.html` | MathJax options: fits displayed formulas wider than the text column, and keeps a formula that is broken across lines from being broken at ":" or `\mid`. |
| `_quarto/pdf-preamble.tex` | LaTeX setup of the PDF: the environments of solutions and `.indent` blocks, page breaks, wrapped code, the Unicode characters notebooks print. |
| `_quarto/compact-html.ts` | Makes each HTML ~540 KB (~40%) smaller (theme CSS in a `<style>` block, the unused icon font removed). Run by `make solhtml` and `make <sheet>`; a plain `quarto render` skips it, and its HTML is just larger. |
| `_quarto/compact_png.py` | Config of `make notebooks`: stores notebook figures as 256-color PNGs, which makes notebooks, HTML and PDFs much smaller with no visible change. Its comment says how to compact a notebook without running it again. |
| `_quarto/margins.awk` | Used by `make check`: finds text that runs into the right margin of a PDF. |
| `_quarto/update-exercises.sh` | Copies the template into a lecture: the first setup and `make update`. |
| `_quarto/example/` | The example sheet and its two notebooks: `make new-sheet` copies them for every new sheet. |

Only in lecture_service, not copied: `skills/slds-lecture-exercise-rollout/SKILL.md`, the procedure an agent follows to roll the template out to a lecture or to convert its sheets.

**Lecture files.** `make update` never touches them.

| File | What it is for |
|---|---|
| `_lecture.yml` | Course subtitle and further Quarto options for all sheets of the lecture ([Setting up a lecture](#setting-up-a-lecture)). |
| `_lecture/` (optional) | Files `_lecture.yml` refers to (e.g. extra CSS), and R helpers that the scripts of several chapters share. |
| `<chapter>/` | The sheets with their notebooks, scripts, figures and tables, and the `Makefile` that includes `quarto.mk` (contract, section 2). |
| `data/` | Data files of the sheets (contract F4). |
| `../exercises-pdf/` | In the lecture root: the committed exercise PDFs (contract F5). |
| legacy folders (e.g. `*-tex/`), environment files | Whatever else the lecture keeps. |

Nothing lecture-specific goes into `_quarto/`; it belongs in `_lecture.yml` or `_lecture/`.

## Writing a new sheet

1. In `exercises/`: `make new-sheet chapter=<chapter> sheet=<sheet>`. It copies the example sheet to `<chapter>/<sheet>.qmd` with notebook links and embeds filled in, copies its two notebooks, and creates the chapter's `Makefile`; it never overwrites a file. Start every sheet like this, not by copying another sheet. For a pen-and-paper sheet, delete the two notebooks and, in the `.qmd`, the `notebook-view` block, the libraries hint and the code tabsets.
2. In the `.qmd`, replace the placeholders (written as `[…]`, so the new sheet renders right away) and leave out what the sheet doesn't need, following the contract. The code tabset under b) is only for code handed out with a task; most code tasks have code only in the solution.
3. In the notebooks, fill in the `import` cell, keep the `setup` cell, and replace the example cells with the labeled cells the sheet embeds (contract, section 5). Figures and tables whose code the sheet doesn't show come from scripts in `rsrc/` (contract F6, G1, TB4); hand-made images go into `figure_man/` (F4, G2).
4. In the chapter folder: run every changed script in `rsrc/` (F6) and, with `make notebooks`, the notebooks; `make <sheet>` renders the HTML for a quick look; `make all` builds the committed outputs.
5. In `exercises/`: `make check`. Read the exercise PDF and the HTML (contract, section 6), then commit the sheet, its notebooks and scripts with what they wrote, and the outputs (contract F5).

## Running the notebooks

- `make notebooks` in a chapter folder runs every `sol_` notebook of the chapter top to bottom with the kernel it declares (`jupyter nbconvert --execute --inplace`) and saves it with its outputs. To run only one sheet's: `make notebooks NOTEBOOKS="sol_<sheet>_R.ipynb sol_<sheet>_py.ipynb"`. A notebook with another kernel than `ir` / `python3` (contract N1) fails here: select the right kernel in Jupyter or VS Code and save the notebook.
- A cell that runs longer than 30 minutes stops `make notebooks` with an error instead of letting it wait forever (e.g. for a kernel that asks for input; `quarto.mk` explains the case of torch).
- One BLAS/OpenMP thread unless set otherwise (`make notebooks OMP_NUM_THREADS=4`): multithreaded BLAS made notebooks with small data many times slower. A notebook that needs more threads sets them in its `setup` cell (contract N2).
- R packages that run Python themselves (keras3, reticulate) download their own Python environment on first use (about 2 GB) unless they are pointed at an existing one; note this in the lecture's environment file.

## Outputs and build

- Profiles: `solution`, the default (also for a plain `quarto render` and VS Code's preview), with solutions and "Show All Solutions"; `exercise` (`make expdf`) without them.
- Targets, in a chapter folder (`quarto.mk`) or in `exercises/` (`Makefile`, `make help` lists them):

  | Target | Where | Does |
  |---|---|---|
  | `make all` | chapter | the committed outputs of every sheet: `<sheet>.html`, and `<sheet>_ex.pdf` moved to `exercises-pdf/`; stops at the first failed render |
  | `make <sheet>` | chapter | one solution HTML for a quick look (the same file as `make solhtml`), then cleans up |
  | `make solhtml`, `make expdf`, `make solpdf` | chapter | `<sheet>.html`, `<sheet>_ex.pdf`, `<sheet>_all.pdf` of every sheet, in the chapter folder, where git ignores the PDFs |
  | `make notebooks` | chapter | runs the `sol_` notebooks ([above](#running-the-notebooks)) |
  | `make clean` | chapter | removes temporary files |
  | `make all` | `exercises/` | `make all` in every chapter, one after the other (chapters share `exercises/.quarto`, which `clean` deletes, so never run them in parallel) |
  | `make new-sheet chapter=<chapter> sheet=<sheet>` | `exercises/` | creates a sheet ([above](#writing-a-new-sheet)) |
  | `make check` | `exercises/` | the render check of CI: renders the HTML and both PDFs (the one with solutions only for the check) of every chapter, or with `chapters="<changed entries of exercises/>"` of those (every chapter if a shared entry such as `_quarto` or `latex-math` is among them); fails if a render fails (also on a formula command MathJax doesn't know), an `_ex.pdf` contains a "Solution" label, an `_all.pdf` shows the placeholder of an output the PDF can't display, or text runs more than 3.5 mm into the right margin of a PDF. Without chapters it passes and says that nothing was checked |
  | `make update` | `exercises/` | updates the template files and the CI workflow from lecture_service (`branch=<name>` for a branch) |

- Render with Quarto 1.10 (CI uses 1.10.19), after re-running every notebook and script that changed. Quarto 1.7 ignores the notebook links of `notebook-view`.
- Rendering an unchanged sheet again gives the same PDF, byte for byte, so git shows only real changes (the HTML too, except for sheets with widgets, which get new random IDs).
- `embed-resources` downloads the scripts a page links to and embeds them. If that fails (e.g. an antivirus scanning HTTPS connections), the render log says "Could not fetch resource" and the HTML is not fully self-contained.
- pdfLaTeX stops at a Unicode character it has no definition for. `_quarto/pdf-preamble.tex` defines the ones notebooks commonly print (Greek letters, sub- and superscripts, math symbols, check marks); another one gets one line there (in lecture_service). A character only one lecture needs can go into its `_lecture.yml` (below).
- Toolchain for rendering: Quarto; LaTeX with pdfLaTeX (with TinyTeX, Quarto installs missing packages itself; a minimal TeX Live also needs `needspace`, `enumitem`, `fvextra` and `float`; `quarto update tool tinytex` if TinyTeX is too old); `pdftotext` (poppler or Xpdf) for `make check`. Rendering runs no code, so it needs neither R nor Python. To run the notebooks and the scripts in `rsrc/`: Jupyter with the kernels `ir` and `python3`, Pillow, and R and Python with the packages of the lecture's environment file.

## Setting up a lecture

The skill `slds-lecture-exercise-rollout` (lecture_service, `exercises-template/skills/`) guides an agent through the whole rollout: setup, converting LaTeX, Rnw and Rmd sheets, fixing Quarto sheets, checking the result. The setup alone, from the lecture root, in a branch:

```sh
mkdir -p exercises
echo 'subtitle: "[<course name>](<course website>)"' > exercises/_lecture.yml
curl -fsSL -o update-exercises.sh https://raw.githubusercontent.com/slds-lmu/lecture_service/main/exercises-template/_quarto/update-exercises.sh
bash update-exercises.sh    # a lecture_service branch as argument, default main
rm update-exercises.sh
```

- It copies the template files into `exercises/` and the CI workflow into `.github/workflows/`, replacing files of the same names ([Files and ownership](#files-and-ownership)): rename a lecture's own version that is still needed before (e.g. a build of legacy sheets: `git mv exercises/Makefile exercises/legacy.mk`). `git status` shows what changed. Without network, from a local copy of the template: copy what the `cp` lines of its `_quarto/update-exercises.sh` copy, to the same places.
- Every folder whose `Makefile` includes `../quarto.mk` is a chapter that `make all` and `make check` build; a folder without sheets loses the include.
- Decide once for the lecture whether each sheet is one file or keeps each exercise in a file of its own (contract F7), and note it in the lecture's `AGENTS.md`. One file per sheet is recommended:
  - The sheet is what is built, checked, published and given its notebooks. One file shows it as the students get it, and the preview works on it; an exercise file can't be rendered on its own.
  - Numbers, references between exercises and paths stay in one place.
  - Reuse, the reason for separate files in the LaTeX sheets, hardly occurs: in the four piloted lectures almost no exercise file served two sheets (the shared ones were versions of one sheet, which git keeps, or SL's collections, which are pools, not sheets). Converting LaTeX sheets merges exercise and solution files anyway.

  Exercise files suit authors who want to edit one exercise at a time, as with the LaTeX children. The build and the checks are the same either way.
- Then `make check` in `exercises/`. Quarto reads every `.qmd` of the project at each render, so one broken include stops all renders.
- **`_lecture.yml`** holds what differs between lectures: the subtitle (without a course website `subtitle: "<course name>"`; keep the quotes, YAML reads a value starting with `[` as a list) and further Quarto options for all sheets. It is merged into `_quarto.yml`: single values set here win, lists are combined. Write options that `_quarto.yml` sets as a list as a list too, e.g. an extra LaTeX package:

  ```yaml
  format:
    pdf:
      include-in-header:
        - text: \usepackage{<package>}
  ```

  Without the `-`, the entry replaces the template's LaTeX preamble and the render fails. Files these options refer to go into `exercises/_lecture/`. Without `_lecture.yml`, the sheets have no subtitle. A subtitle without link that equals the name of a file or folder (e.g. `Demo` next to `demo/`) comes out as a path (`../Demo`).
- **Update** with `make update` in `exercises/`; review the changes with `git diff`, re-render the sheets if the layout changed, and commit.

## Design decision: code lives in notebooks

- **Rule:** all R and Python code the sheet shows (code handed out with a task and solution code) is stored in one Jupyter notebook per language and embedded into the `.qmd`. Figures and tables whose code the sheet doesn't show come from scripts in `rsrc/`, which save them as files (contract F6). The `.qmd` holds text, math and tables, and no code.
- **Why not code chunks in the `.qmd`:**
  - *Both languages run natively.* A `.qmd` runs one engine with one kernel: under knitr, Python runs through reticulate inside R; under the Jupyter engine with a Python kernel, R chunks are not executed (tested with Quarto 1.7.27). The notebooks run in the kernels `ir` and `python3`, as students run them.
  - *Students get the solution code as notebooks* from the sheet's "Notebooks" list.
  - *Rendering runs no code:* it is fast, needs neither the R nor the Python ML environment, gives the same results every time and doesn't repeat slow computations. Quarto's `freeze` doesn't help: it is skipped when single files are rendered, as the Makefile does.
- **Accepted costs:** embedded output and script figures can be out of date (re-run the notebooks and scripts before rendering), and embeds need cell labels and, inside a subtask, an `.indent` block (contract T3).
