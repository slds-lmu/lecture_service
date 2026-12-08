# Lecture Agents file

## General

- For LaTeX slides: Respect the rules in `.agents/rules-slides.md`
- For R code: Respect the rules in `.agents/rules-rcode.md`

## Exercise sheets
- Quarto exercise sheets follow `exercises-template/README.md` (binding rules, build, notebooks).
- To roll the template out to a lecture (`lecture_*`), follow its section "Adopting the template";
  for sheets in LaTeX, Rnw or Rmd also "Converting existing sheets".
- Change the template only in `exercises-template/`, never in a lecture's copy.

## Maths and formulas
- Have a clean "notation.tex" that contains abbreviations for important symbols, which are used often.
  All symbols have short comment what they represent.
- use $$ for math-mode not \[
- Use proper spacing in math mode:
  - include spaces around binary operators in source (for readability),
  - keep function applications and subscripts consistent,
  - avoid cramped expressions when line breaks or display math improve readability.

## Further agents files
- Read and respect all files in the `.agents` folder


