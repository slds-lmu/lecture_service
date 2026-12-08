---
name: slds-lecture-exercise-rollout
description: Roll out the SLDS Quarto exercise-sheet template to a lecture repository. Installs or updates the template in exercises/, converts LaTeX, Rnw or Rmd sheets, brings Quarto sheets in line with the sheet contract (SHEET_CONTRACT.md) by small source fixes, and verifies that every changed sheet keeps its content and renders as expected. Use this skill whenever the user wants to adopt, set up, apply or update the exercise template in a lecture, migrate or convert exercise sheets to Quarto, check whether a sheet is supported by the template, or fix a sheet that breaks the exercise rules or fails make check, even if they name neither the template nor the contract.
compatibility: Needs git and the lecture repository. Rendering needs Quarto 1.10, pdfLaTeX and pdftotext; running notebooks and the scripts in rsrc/ needs Jupyter with the kernels ir and python3, R and Python. Without them, only the sources are fixed.
---

# Roll out the exercise template to a lecture

The SLDS lectures write their exercise sheets as Quarto files that share one template. The template supports the sheets that follow its contract, `exercises/SHEET_CONTRACT.md`, and nothing else: where a sheet and the template don't fit, the sheet is changed, never the template. A lecture is rolled out once, so this skill is a procedure with standard tools (grep, git diff, make, pdftotext), not a tool chain.

What the user relies on:

1. **The content of a sheet stays the author's.** Tasks, solutions, numbers, code and their order stay as written; the rollout changes only what embeds them in the template: file layout, markup, notebooks, scripts. Where the contract requires something the source lacks (learning goals, a title, the second language of a code task), the user decides, and it is listed for the author's review. The diff of the sheet shows that nothing else changed.
2. **The template files in the lecture are not edited** (README, Files and ownership). `make update` replaces them, so a local patch would disappear. What a lecture needs for all its sheets goes into `exercises/_lecture.yml` or `exercises/_lecture/`; a defect of the template is reported for lecture_service, with the smallest sheet that shows it.
3. **Nothing is deleted, committed or pushed without the user's word.**
4. **The report says what was run and what was not.** A sheet that was fixed but not rendered is reported as such.

Read the contract completely before judging a sheet: `exercises/SHEET_CONTRACT.md` once the template is installed, before that the template's own copy (`../../SHEET_CONTRACT.md` from this file, in lecture_service's `exercises-template/`). Its rule IDs (T6, M4, …) are used below. The template's `README.md` (same places) describes the files, the build and the setup; this skill refers to it instead of repeating it. Where this skill differs from the contract or the README, the contract and the README win.

## 1. Look, then ask

In the lecture root:

```sh
git status --short | head; git branch --show-current
ls exercises; grep -l 'quarto\.mk' exercises/*/Makefile     # chapters of the template, if installed
find exercises -name '*.qmd' -o -name '*.Rnw' -o -name '*.Rmd' -o -name '*.tex' | sed 's|/[^/]*$||' | sort | uniq -c
quarto --version; Rscript --version | head -1; pdflatex --version | head -1; pdftotext -v 2>&1 | head -1; jupyter kernelspec list
```

Then ask, in one round and with the question tool if there is one, what is still open:

- **Scope:** which chapters or sheets; only report, fix the Quarto sheets, or also convert legacy sheets (real work per sheet); exercise sheets only, or also the in-class sheets (`ic_…`, `_ic_<n>`).
- **Subtitle:** course name and website, if `exercises/_lecture.yml` doesn't exist.
- **Template source:** lecture_service on GitHub (branch `main` unless named) or a local copy of `exercises-template/`.
- **Rendering:** if tools are missing, work on sources only, or render elsewhere (a container, another machine).
- **Notebooks:** whether they may be run (needs the lecture's R and Python packages, can take long).
- **Exercise files:** whether each sheet is one file, or keeps each exercise in a file of its own (contract F7), for all sheets of the lecture. Ask only if neither the lecture's `AGENTS.md` nor its Quarto sheets show it. Recommend one file per sheet, with the reasons the README gives (Setting up a lecture). Either way, the rest of this procedure is the same.

Don't ask for what the repository tells you (repository name, default branch, which sheets exist), and don't ask for permission for each formal fix.

## 2. Set up or update the template

Work in a branch, from a clean working tree; the setup is one change, the sheets come after it.

1. Set up or update the template as the README says (Setting up a lecture), with the subtitle and the template source from step 1: `make update` in `exercises/` if the template is there, otherwise the commands there.
2. `git status` shows what the setup replaced and deleted; the whole old `exercises/_quarto/` is gone. A sheet that included an old file: an include of math macros or a toolbar is deleted (the sheet header covers both, B1), included text is pasted into the sheet. A file that `_lecture.yml` or the code of a figure (`source()`, an R helper) still needs is restored with git into `exercises/_lecture/`, and the path is changed. PDFs that an older template committed next to the sheets (`<chapter>/<sheet>_ex.pdf`, `<sheet>_all.pdf`) are removed with `git rm`, with the user's yes: they are no longer committed there (contract F5). `exercises-pdf/<sheet>_all.pdf` stays until the course website no longer links it; ask the user.
3. If rendering is possible: `make check` in `exercises/`. An old include (step 2.2) stops every render; fix that first.
4. If the lecture's `AGENTS.md`, `CLAUDE.md` or README describe another way of writing or building sheets, show the user the passages and propose the change: a line in the lecture's `AGENTS.md` that exercise sheets follow `exercises/SHEET_CONTRACT.md` and `exercises/README.md`. Scripts that rewrite notebook kernels conflict with N1. If the lecture chose exercise files (step 1), propose a further line there: its sheets keep each exercise in `<chapter>/_exercises/` (contract F7).

## 3. One sheet at a time

Finish a sheet before opening the next one, so every difference can be traced to its edit. Begin with the sheets that look simplest: they show soonest whether the setup works.

**3.1 Keep the "before".** The committed PDFs of the sheet go into a scratch folder outside the repository, `$OLD` below: `exercises-pdf/<sheet>_ex.pdf`; from an older setup also `<sheet>_all.pdf` (in `exercises-pdf/` or next to the sheet); for a legacy sheet the old PDFs in `exercises-pdf/`. Take them from git, at the commit the branch started from (`BASE=$(git merge-base HEAD <default branch>)`, then `git show "$BASE":exercises-pdf/<sheet>_ex.pdf > "$OLD/<sheet>_ex.pdf"`): renders overwrite them, and step 2.2 may have removed some. If git has no PDF with solutions of the sheet, render one before the first edit: `make -C exercises/<chapter> solpdf`, then copy `exercises/<chapter>/<sheet>_all.pdf` to `$OLD`.

**3.2 Find the deviations.** Read the sheet against the contract. The common deviations, in `exercises/`:

```sh
S=$(ls */*.qmd */_exercises/*.qmd 2>/dev/null | grep -v '^_quarto/')   # the sheets and their exercise files (F7)
grep -HnE '\{=latex\}|\\(needspace|vspace|newpage|noindent|bigbreak|lz|dlz|textit|textbf|texttt|emph|label|ref|eqref|newcommand|coloneqq|scalebox|resizebox|mathclap|intertext)\b|\\\[|\\tag\*?\{[^}]{5,}|mathds\{1\}|\\(hat|tilde|bar|vec)\\[a-zA-Z]|group="|when-profile|\.solution\b|eval=(false|FALSE)|label="|fig-pos|\.columns|\{python\}|\*Hint|^\*\*\*\s*$|^ *[0-9]\) |INSERT_|figure/[^)]*\.pdf|\{\{< include|<(br|div|span|img)\b|callout-(important|caution)|^ *```+ *\{r' $S |
  grep -vE 'group="language"\}$|label="Hint: Useful libraries"\}$|include (/_quarto/header\.qmd|tables/[^ ]+\.md|_exercises/[^ ]+\.qmd) >\}\}$'
# fences directly below a line of text (L1)
awk 'FNR == 1 {p = ""; f = 0} /^ *```/ {f = !f} !f && /^ *:::+ *\{/ && p ~ /[^ ]/ && p !~ /^ *(:::|#|[{][{]<)/ {print FILENAME ":" FNR ": " $0} {p = $0}' $S
# headings other than "## Exercise <N>: <Title>", outside code; in an exercise file, any (F7)
awk 'FNR == 1 {f = 0} /^ *```/ {f = !f} !f && /^#{1,2} / && (FILENAME ~ /_exercises\// || !/^## Exercise [0-9]+: /) {print FILENAME ":" FNR ": " $0}' $S
# a displayed formula after a blank line, with the text it follows (M1)
awk 'FNR == 1 {p = ""; q = ""; f = 0} /^ *```/ {f = !f} !f && p !~ /[^ ]/ && q != "" && /^ *([$][$]|\\begin[{](align|gather|equation|multline|flalign|alignat))/ && q !~ /^ *(:::|#|[{][{]<|[|]|!\[|```|<)|([$][$]( *[{]#eq-[^}]*[}])?|\\end[{][a-z]+[*]?[}]) *$/ {print FILENAME ":" FNR ": " q} {p = $0} /[^ ]/ {q = $0}' $S
# text directly above code, a table, a figure or a tabset that doesn't end with a colon (T6)
awk -v x='(:|^ *(:::.*|```.*|[|].*|#+ .*|[{][{]<.*|[*][*].*|[$][$]))$' 'FNR==1 {p=""; f=0} /^ *```/ {if (!f && p != "" && p !~ x) print FILENAME ":" n ": " p; f=!f; p=$0; next} f {next} /^ *([|]|!\[|[{][{]< embed|::: *[{][.]panel-tabset)/ && p != "" && p !~ x {print FILENAME ":" n ": " p} NF {p=$0; n=FNR}' $S
```

The grep also lists code and macros that are fine where they stand (`\texttt` or `\hat\theta` inside a formula, `df.columns` in code); judge each hit by its rule. The two last awk commands list candidates. M1: delete the blank line where the formula continues the text shown; leave it where the formula starts a new paragraph, and where the formula is not indented like its text (a formula at the margin below a list item belongs to no item: indent it, or leave it). T6: add the colon where the text leads into the block ("Get data" → "Get data:"), not after a sentence that merely precedes it. What no grep finds, and needs reading: solutions outside `.sol` (S2), indentation (T2, T3), learning goals (E2), both languages for every code task (C2), where each image comes from (a script in `rsrc/` or `figure_man/`, F4, F6), `ex_` notebooks next to the sheet (F3), the notebooks' kernels, `import` and `setup` cells (N1, N2).

**3.3 Fix.** How much freedom a finding gives:

| Kind | Examples | What to do |
|---|---|---|
| Formal: the words, formulas and code stay | raw LaTeX layout (L2), `\textbf{x}`, `\texttt{x}` in text (L2; inside a formula they stay), `\[…\]` and the blank line before a formula (M1), `\mathds{1}`, `\hat\thetav` (M5), a colon at a lead-in (T6), tabset `group` and titles (C2, C3), a missing blank line (C4, H1), indentation (T2, S3), `fig-pos` (G3), learning goals `1)` → `1.` (E2), YAML keys (Y1), the sheet header (B1) | apply |
| Rewrite: typeset differently or moved, the meaning stays | a text tag moved out of `\tag` (M4); a formula too wide, split (M3); an embed, image or table include moved into `.indent` (T3); a figure chunk → a script saving the PNG at the chunk's size (F6, G1), a table computed in a chunk → a script (TB4); chunks of a sheet share one R session, so figures and tables that share setup code come from one script; a chunk that shows code → notebook cells, or a fenced block if the code can't run (C1, C2, C6); a hand-made image moved to `figure_man/` (F4, G2); an `ex_` notebook removed as F3 says, embeds and `notebook-view` pointed at the `sol_` notebook, deleted only with the user's yes; a hand-made solution or hint wrapper → `.sol` / `.hint` (S4, H1); several solution blocks of a subtask merged (S1); `\coloneqq` and similar replaced (M2); a heading inside an exercise → bold label, a heading line in a callout → its `title` (E1, E5); a raw LaTeX page-break hack dropped, also one printed by a chunk (L2); a cell renamed or the `setup` cell added (N2, N3); exercises renumbered, subtasks relettered, or steps `(i)` made subtasks, each with its own `.sol` (E1, T1), with every reference updated ("as in c)", "Exercise 3") | apply, look at the spot in the outputs, list it in the report |
| Content: something is missing, would be invented, or would be shown to other students | a `content-visible` / `content-hidden` block with `when-profile` (e.g. one version per lecture group; the template builds one version for all, E3, S4), an interactive figure only for the HTML (a chunk with `eval=knitr::is_html_output()`, plotly), which becomes one static figure for both outputs (F6, N6), learning goals (E2), a missing solution (S1), the second language of a code task (C2), a notebook that fails (N5), a widget output (N6), an exercise title | ask; write it only with the user's yes, and list it as added for the author's review |

Errors you notice on the way (a typo, a doubtful formula) are listed in the report, not corrected. Take one kind of fix at a time.

**3.4 Check the content.** `git diff --word-diff exercises/<chapter>/<sheet>.qmd` (and its exercise files in `_exercises/`, F7) shows only formal changes and the rewrites you listed. Anything else is an accident: undo it. Text that moved out of a `.sol` block would be printed in `_ex.pdf`.

**3.5 Render**, one chapter at a time (chapters share `exercises/.quarto`):

```sh
make -C exercises/<chapter> notebooks NOTEBOOKS="sol_<sheet>_R.ipynb sol_<sheet>_py.ipynb"  # only if a notebook changed, with the user's yes
make -C exercises/<chapter> all
make -C exercises check chapters="<chapter>"
```

| Message or symptom | Fix |
|---|---|
| `A line starting with # inside a paragraph` | a blank line before the tab title or heading (C4) |
| `A fence ::: inside a paragraph` | a blank line before the opening fence (L1); a closing fence without its opening one is deleted |
| `A block ::: {.solution}` | `::: {.sol}` (S1) |
| `The HTML can't show \…: MathJax doesn't know it` | the replacement the message names (M2) |
| LaTeX `Undefined control sequence` | a macro `latex-math/combined.qmd` doesn't define: write it out (M2) |
| LaTeX `Extra }` or `Missing $ inserted` | an unbraced macro after an accent, or `\ ` at a line end (M5) |
| LaTeX `Unicode character … not set up for use with LaTeX` | plain ASCII in the notebook; if a package prints it, a `\DeclareUnicodeCharacter` line in `_lecture.yml` (README) and a note for lecture_service |
| an embed's cell or notebook not found | label or file name (N3) |
| the render stops at two embeds in a row | a line of text between them (C5) |
| the render stops with a message about R: `The rmarkdown package is not available`, or no R found | a code chunk left in the sheet (the render runs no R): convert it (C6, fix classes in 3.3) |
| a script in `rsrc/` stops with `there is no package called …`, or a ggplot layer is missing | `library(<package>)` at the top of the script, the package in the lecture's environment file (F6, N9) |
| `make check`: `contains a "Solution" label` | a solution block the exercise profile didn't remove: a hand-made wrapper (S4) |
| solution text in `_ex.pdf` | solution text outside `.sol` (S2) |
| `make check`: `shows a notebook output the PDF can't display` | a static plot (N6) |
| `make check`: text in the right margin (page and words) | split the formula at a relation (M3), shorten inline code, take text out of a table (TB2) |
| the lettering restarts, or text is set as code | indentation (T2, T3, S3) |
| every sheet fails with an include error | an old include in some `.qmd` (step 2.2) |
| no subtitle | `exercises/_lecture.yml` (README, Setting up a lecture) |
| `make notebooks` waits or stops after 30 minutes | the slow or waiting cell; the fix is the author's |
| another sheet of the chapter fails and blocks `make all` | render the sheet alone, in the chapter folder: `quarto render <sheet>.qmd --profile=exercise --to pdf --output <sheet>_ex.pdf`, the same with `--profile=solution` and `--output <sheet>_all.pdf`, `make <sheet>` for the HTML, then `make clean` and `mv <sheet>_ex.pdf ../../exercises-pdf/` |

**3.6 Compare and look.** For both PDFs, compare the words of old and new, then look at the pages:

```sh
words() { pdftotext "$1" - | sed -z 's/-\n//g' | tr -s '[:space:]' '\n'; }
words "$OLD/<sheet>_all.pdf" > "$OLD/all.old.txt"; words exercises/<chapter>/<sheet>_all.pdf > "$OLD/all.new.txt"
git diff --no-index --word-diff "$OLD/all.old.txt" "$OLD/all.new.txt"
pdftoppm -r 50 -png exercises/<chapter>/<sheet>_all.pdf "$OLD/new_all"     # then view the PNGs
```

Every exercise, subtask, figure, table and number of the old PDF is in the new one; each difference has a fix that explains it. `_ex.pdf` has no solution text but all hints and the code handed out with tasks. Subtasks are lettered without a restart. Nothing runs off a page; no figure is tiny or fills a page. The page breaks of contract section 7 hold. In the HTML, if a browser is available, what contract section 6 lists; without a browser, the report says that a person still has to look. If rendering isn't possible, the sheet ends after 3.4 as "source fixed, not rendered".

**3.7 Note** what you changed and found, for the report.

A page break the contract doesn't promise is not a defect. If it makes a PDF hard to read, `{{< pagebreak >}}` between two blocks is the only tool; check both PDFs afterwards, a break that helps one can hurt the other.

## 4. Converting LaTeX, Rnw and Rmd sheets

Only with the user's yes (step 1). A converted sheet goes through step 3 from 3.2 on; its "before" is the old PDF. Step 3.4 has nothing to compare for a new file; the content check is 3.6, where the words of the old PDFs that the new ones lack are the useful list: `comm -23 <(sort -u "$OLD/all.old.txt") <(sort -u "$OLD/all.new.txt")`.

**Where the sources are:**

- I2ML, `exercises/<chapter>-tex/`: `*.Rnw` with `\kopf{<N>}{<Topic>}` (`\kopfic` for in-class sheets) and `\aufgabe{<Title>}{…}` blocks that pull in `ex_rnw/ex_*.Rnw`; solutions in `ex_rnw/sol_*.Rnw`; R in knitr chunks.
- IML: `hw_<topic>.tex` and `ic_<topic>.tex` (`\kopf{<N>}`, `\kopfic{<N>}`) pulling in `\aufgabe{<Title>}{…}` from `ex_tex/`; solutions in `*_sol.tex`; code in `code/`, `rsrc/` or `*_R_sol.Rmd`.
- Optimization: one folder per sheet, `exercise-<NN>/` with `ex<N>.Rnw` / `sol<N>.Rnw` (`\kopfsl{<N>}{<Topic>}`) and children in `ex_rnw/`; R only.
- SL: `ex_<sheet>.Rnw` / `sol_<sheet>.Rnw` (in-class `ic_…`) with children in `ex_rnw/`, plus Quarto companions in `<chapter>-quarto/` that hold the code parts (texts inserted from `*_texts.ipynb` by `replace_texts.py`): both are merged into one sheet, the `INSERT_<key>` placeholders replaced by their text.
- AppML: one `.Rmd` per sheet, solutions switched by `show.solution`, Python in `<name>_py.ipynb`.

**Procedure:**

1. Collect what belongs to the sheet: exercise text, solutions (often a separate file), figures, data, code. Compare the sources with the committed PDF in `exercises-pdf/` (`git log` of both): convert the newer one and list the differences. Of several versions in a folder (`ex4.tex`, `ex4_alt.Rnw`, `ex4_old.tex`), convert the one the committed PDF shows. A pool of exercises to choose from is not a sheet and stays in the legacy folder.
2. `make new-sheet chapter=<chapter> sheet=<sheet>` in `exercises/` (README: Writing a new sheet, also for a pen-and-paper sheet), in the folder named as in the slides, next to the legacy `<chapter>-tex/`. If the legacy folder has the chapter's name itself, first `git mv <chapter> <chapter>-tex` (a plain `mv` loses files the lecture's `.gitignore` ignores). Sheets numbered instead of grouped by chapter go to the chapter of their main topic; a sheet split into parts (`ex14_a`, `ex14_b`) becomes `<topic>_1`, `<topic>_2`, titled with the lecture's numbering ("Exercise 14a"), with the references across the parts fixed. One `## Exercise <N>` per source exercise, each solution directly below its subtask. With exercise files (step 1), the heading stays in the sheet and the rest of the exercise goes into `_exercises/<name>.qmd` (F7).
3. Code the sheet shows into the two notebooks: labeled cells, run, embedded. The `setup` cell gives every figure the default size; check each figure and give a tall one its own size (N8). Figures and tables whose code the sheet doesn't show into scripts in `rsrc/`, run, their files shown in the sheet (F6, G1, TB4).
4. What the contract requires and the source lacks is content (3.3). A port to the other language uses the same data and settings and is run and compared (scipy's Nelder–Mead needs R's initial simplex, `initial_simplex`, or the fit barely moves).
5. In the same branch, delete the legacy sources of the converted sheet only when the user says so: its sheet, exercise and solution files and the figures and code only it uses; a child another legacy sheet includes stays (`grep -rn <child> exercises/`). The old PDFs in `exercises-pdf/` go once the course website links the new ones.

**Mapping:**

| Source | Sheet |
|---|---|
| `\kopf{<N>}{<Topic>}`, `\kopfsl`, `\kopfic`, Rmd `title` / `output` | YAML header (Y1–Y3) |
| `\aufgabe{<Title>}{…}` with the child it pulls in, Rmd `# 1 <Title>` | `## Exercise <N>: <Title>` and learning goals (Rmd: its "Goal" section); the child's text, with its solution, in the sheet or in its exercise file (F7); a child that several sheets use becomes a copy in each |
| a setting for the whole sheet before Exercise 1 (Optimization's `allgemein`) | a paragraph with a bold title after the sheet header (B3) |
| `\begin{enumerate}[a)] \item`, `\item[1)]`, Rmd `## 1.1 …` | subtasks `a)`, `b)` (T1) |
| nested `enumerate` | `(i)`, `(ii)` or `-` bullets (T4) |
| `sol_*.Rnw`, `*_sol.tex`, `\begin{loesung}`, Rmd `show.solution` blocks | one `::: {.sol}` per subtask, directly after it, in the same file as the task (S1) |
| `\textit{Hint:} …`, "(Hint: …)" inside the text, Rmd `<summary>**Hint 1**</summary>` | `::: {.hint}` (H1) |
| `\url{u}`, `\href{u}{t}`, `\footnote{t}` | `<u>`, `[t](u)`, `^[t]` (L4) |
| `tabular`; `sidewaystable`, `\resizebox`, `\newgeometry` around a wide table | a pipe table (TB1) that fits the page, split into two if needed (TB2) |
| `\includegraphics{figure/x.pdf}` | if the code that made it exists, a script (F6, G1); otherwise a PNG in `figure_man/` (G2) |
| TikZ / pgfplots picture | a script in `rsrc/` that draws it (in ggplot2 4.x, `geom_label()` needs `fill = "white"`), or a PNG made once from it in `figure_man/`, with the TikZ source next to it (F4) |
| numbered `equation`, `align` | `$$…$$`, `align*`; references in words (M1, M6) |
| knitr or Rmd chunk (`<<…>>=`); Rmd `setup.R` | as a chunk of a Quarto sheet (3.3): a script for a figure or table, notebook cells for code the sheet shows; the `import` cell |
| Python notebook with tasks and solutions | its code in `sol_<sheet>_py.ipynb`, the text in the `.qmd` |
| `\Sexpr{expr}` | the computed value |
| `algorithm` / `algorithmic`; theorem; proof; `\fbox`, framed remarks | numbered list; `**Theorem (<Name>).**`; `::: {.proof}`; callout |

Single commands and layout (`\textbf`, `\[…\]`, `\label`, `\newcommand`, `\vspace`, `\lz`, answer space, …) are written as the contract's rules say (L2, M1, M2, M6, TB3); the grep of 3.2 finds the ones left over.

## 5. Report

```markdown
# Exercise template rollout: <lecture>, <date>

<n> sheets conform, <n> fixed, <n> with open questions, <n> legacy sheets not converted.

## Template
Installed or updated from <source>; files of the lecture renamed or restored; `make check`: passed | failed | not run.

## Sheets
### <chapter>/<sheet>
- Fixed: <rule IDs with counts and lines changed, e.g. T6 ×4 (4 lines), M4 ×10 (10 lines)>
- Added for review: <drafted learning goals, …> | none
- Errors noticed, not changed: <line, what> | none
- Open questions: <what and the question> | none
- Content: word diff of the source and of both PDFs: <no difference | each difference with its fix>
- Rendered and looked at: <pages before → after>, `make check` passed | not rendered: <why>

## Not sheet fixes
<template or lecture problems, with the smallest sheet that shows them>

## Run and not run
<what was executed here, and what is only expected>
```
