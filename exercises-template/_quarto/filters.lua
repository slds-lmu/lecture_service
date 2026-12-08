-- filters.lua
--
-- Lua filters of the exercise sheets. SHEET_CONTRACT.md specifies the sheets they
-- support; its section 7 lists what they guarantee. Three passes (the list at the end):
--
-- 1. The block types (contract L1):
--   ::: {.sol}     solution of the preceding subtask; kept only with the "solution"
--                  profile. HTML: <details> with a "Solution" summary; PDF: the
--                  label, then the solution, indented (the list environment
--                  solution-block of pdf-preamble.tex).
--   ::: {.hint}    hint; in both profiles. HTML: <details> with the label "Hint"
--                  (or the label attribute); PDF: the label, then the hint.
--   ::: {.indent}  embeds, images and included tables of a subtask (contract T3); PDF: the
--                  list environment indent-block of pdf-preamble.tex.
--   A fence ::: or a line starting with # inside a paragraph, and a block
--   ::: {.solution}, stop the render.
--
-- 2. Page breaks in the PDF: space requests (\Needspace, pdf-preamble.tex) in front
--    of what must not be separated from what follows it (contract, section 7). Tab
--    titles are handled in pdf-preamble.tex: Quarto makes them only after the
--    filters. In the HTML, a paragraph ending with ":" is kept with what follows
--    when printed (class keep-next, theme.scss). A displayed formula needs nothing:
--    written directly below its text (contract M1), it is part of that paragraph.
--
-- 3. Formulas in the HTML: a command MathJax doesn't know stops the render.

local function latex_env(div, env)
  return {
    pandoc.RawBlock("latex", "\\begin{" .. env .. "}"),
    div,
    pandoc.RawBlock("latex", "\\end{" .. env .. "}")
  }
end

-- Every space request is the strict \Needspace: it breaks only if the space is
-- really missing; \needspace would offer a cheap break in front of the block,
-- which LaTeX also takes on pages with room left (the PDFs have \raggedbottom).
local function needspace(lines)
  return pandoc.RawBlock("tex", "\\Needspace{" .. lines .. "\\baselineskip}")
end

-- 1. Block types

-- label, then content: in HTML a <details> with the label as <summary>; in PDF
-- the label, kept with the first lines of the content (a code chunk or a Div
-- such as a tabset: the label plus a tab title's 14 lines; text: a few lines)
-- by a space request in front of it and \nopagebreak after it.
local function collapsible(label, content)
  local blocks = pandoc.Blocks({})
  if FORMAT:match("latex") then
    local nxt = content[1]
    blocks:insert(needspace((nxt and (nxt.t == "Div" or nxt.t == "CodeBlock")) and 16 or 6))
    blocks:insert(pandoc.RawBlock("latex", pandoc.write(pandoc.Pandoc({ pandoc.Plain({ label }) }), "latex")
      .. "\\nopagebreak"))
    blocks:extend(content)
    return blocks
  end
  blocks:insert(pandoc.RawBlock("html", "<details>\n<summary>"))
  blocks:insert(pandoc.Plain({ label }))
  blocks:insert(pandoc.RawBlock("html", "</summary>"))
  blocks:extend(content)
  blocks:insert(pandoc.RawBlock("html", "</details>"))
  return blocks
end

-- Two mistakes that Pandoc reads as plain text, so that the outputs are silently
-- wrong; the render stops instead. (assert, not error(): Quarto turns error() into
-- a log line that doesn't stop the render.)
-- - A fence ::: directly below a line of text (contract L1): no block is made, and
--   a solution written like this would be printed in the exercise PDF.
-- - A tab title or heading without a blank line before it (contract C4): "### Python"
--   becomes text of the paragraph above and the tab is missing. (Not after an
--   embed: Quarto pastes the cells in as blocks.)
local function Para(para)
  local inl = para.content
  for i, x in ipairs(inl) do
    if x.t == "Str" and x.text:match("^:::") then
      assert(false, "\n\nA fence ::: inside a paragraph: an opening fence needs a blank line before it"
        .. " (SHEET_CONTRACT.md, L1), and a closing fence the fence it closes:\n  "
        .. pandoc.utils.stringify(para) .. "\n")
    end
    if x.t == "Str" and x.text:match("^#+$") and i > 1 and inl[i - 1].t == "SoftBreak"
        and inl[i + 1] and inl[i + 1].t == "Space" then
      assert(false, "\n\nA line starting with # inside a paragraph: a heading or tab title needs a"
        .. " blank line before it (if the # is text, move it away from the start of the line):\n  "
        .. pandoc.utils.stringify(para) .. "\n")
    end
  end
end

-- ::: {.solution} is Quarto's own proof type "Solution": printed in every profile, so
-- also in the exercise PDF. (Quarto hands its proof blocks, .proof / .remark /
-- .solution, to a filter as Proof nodes, not as Divs.)
local function Proof(proof)
  if proof.type == "Solution" then
    assert(false, "\n\nA block ::: {.solution}: a solution is ::: {.sol} (SHEET_CONTRACT.md, S1)."
      .. " Quarto prints a .solution block as a proof, also in the exercise PDF.\n")
  end
end

local function Div(div)
  if div.classes:includes("sol") then
    -- the profile is checked here: a content-visible div made by this filter would
    -- come too late, Quarto evaluates those before user filters
    if not quarto.project.profile:includes("solution") then
      return {}
    end
    div.content = collapsible(pandoc.Strong("Solution"), div.content)
    if FORMAT:match("latex") then
      return latex_env(div, "solution-block")
    end
    return div
  end
  if div.classes:includes("hint") then
    div.content = collapsible(pandoc.Emph(div.attributes.label or "Hint"), div.content)
    return div
  end
  if div.classes:includes("indent") and FORMAT:match("latex") then
    return latex_env(div, "indent-block")
  end
  -- Tables side by side (::: {layout-ncol=2}): Quarto lays out the blocks of the
  -- div only after this filter, so a space request in front of a table (Table
  -- below) would become a layout cell of its own and the tables would stack.
  -- They are marked and get none: Quarto sets the row as one box, which can't
  -- break across pages anyway.
  if FORMAT:match("latex") and (div.attributes["layout-ncol"] or div.attributes["layout-nrow"]
      or div.attributes["layout"]) then
    return div:walk({
      Table = function(t)
        t.attributes["sheet-layout"] = "1"
        return t
      end
    })
  end
end

-- 2. Page breaks

-- Pandoc writes pipe tables as longtable, which breaks between any two rows;
-- a table of up to 10 rows requests the space for all of them.
local function Table(t)
  if FORMAT:match("latex") then
    if t.attributes["sheet-layout"] then  -- side by side: no request (Div)
      t.attributes["sheet-layout"] = nil
      return t
    end
    local nrows = 0
    for _, body in ipairs(t.bodies) do
      nrows = nrows + #body.body
    end
    if nrows <= 10 then
      return { needspace(nrows + 5), t }
    end
  end
end

local function is_list(block)
  return block.t == "OrderedList" or block.t == "BulletList"
end

local function is_code_like(block)
  return block.t == "CodeBlock"
    or (block.t == "Div" and (block.classes:includes("cell") or block.classes:includes("quarto-embed-nb-cell")))
end

-- the space request a block starts with (a Div: a hint's label, a table in an
-- .indent block; a list: the same in its first item), removed from it; the
-- caller requests more in front of what leads into the block. (Inner block
-- lists are processed first, so their requests are already in place.)
local function take_needspace(block)
  local content = block and ((block.t == "Div" and block.content)
    or (is_list(block) and block.content[1]))
  local first = content and content[1]
  local n = first and first.t == "RawBlock" and first.text:match("^\\Needspace{(%d+)\\baselineskip}")
  if n then
    content:remove(1)
    return tonumber(n)
  end
  return nil
end

-- rough number of lines of a list item (~95 characters per line, a display
-- formula 3 lines, a hint its own request); the item's own request (at its
-- start) is removed: the caller requests the lines in front of the list
local function item_lines(item)
  local n = 0
  for k, blk in ipairs(item) do
    local own = blk.t == "RawBlock" and blk.text:match("^\\Needspace{(%d+)\\baselineskip}")
    if own and k == 1 then
      item:remove(1)
      return item_lines(item)
    elseif blk.t == "Para" or blk.t == "Plain" then
      local displays = 0
      for _, inl in ipairs(blk.content) do
        if inl.t == "Math" and inl.mathtype == "DisplayMath" then
          displays = displays + 1
        end
      end
      n = n + math.ceil(#pandoc.utils.stringify(blk) / 95) + 3 * displays + 1
    elseif blk.t == "Div" then
      n = n + (take_needspace(blk) or 6)
    elseif blk.t ~= "RawBlock" then
      n = n + 3
    end
  end
  return n
end

-- A list kept with the block after it: a subtask followed by its .indent block
-- (pass 1 has made it \begin{indent-block}), or a list whose last item ends
-- with ":". The end of a list offers a page break (\@endparpenalty), the start
-- of a following list environment another (\@beginparpenalty, skipped after
-- \@nobreaktrue).
local function leads_on(block, nxt)
  if not (is_list(block) and nxt) then
    return false
  end
  if nxt.t == "RawBlock" and nxt.text:match("^\\begin{indent%-block}") then
    return true
  end
  return pandoc.utils.stringify(block.content[#block.content]):match(":%s*$") ~= nil
end

-- A paragraph kept with the block after it: the text before a hint (a subtask
-- and its hint), one ending with ":" (contract T6), and a bold label that stands
-- for a heading inside an exercise (**Split points**, **Case 1:** $y = 1$;
-- contract E1). The space for both is requested
-- in front of the paragraph, and no page break comes after it. Returns the lines
-- to request, or nil; true as second value if the request of the next block (a
-- table's) is replaced by this one.
local function kept_with_next(b, nxt)
  if not ((b.t == "Para" or b.t == "Plain") and nxt) then
    return nil
  end
  if nxt.t == "Div" and nxt.classes:includes("hint") then
    return (take_needspace(nxt) or 6) + 3  -- the hint's label request moves here
  end
  -- text that ends with a displayed formula (contract M1) leads into nothing
  local last = b.content[#b.content]
  if last and ((last.t == "Math" and last.mathtype == "DisplayMath")
      or (last.t == "RawInline" and last.format:match("tex"))) then
    return nil
  end
  local text = pandoc.utils.stringify(b)
  local label = b.content[1] ~= nil and b.content[1].t == "Strong" and not text:match("[%.%?!]%s*$")
  if not (label or text:match(":%s*$")) then
    return nil
  end
  if is_code_like(nxt) then
    return 8
  elseif nxt.t == "Div" then
    -- a hint: its label's request moves here; a tabset: its tab title requests 14 lines
    return (take_needspace(nxt) or 14) + 3
  elseif nxt.t == "RawBlock" then
    local n = nxt.text:match("^\\Needspace{(%d+)\\baselineskip}")
    if n then
      return tonumber(n) + 3, true
    end
  elseif nxt.t == "Figure" or nxt.t == "Table" then
    return 12
  elseif is_list(nxt) then  -- its first item may start with a request (hint)
    return (take_needspace(nxt) or 3) + 3
  end
  return 6  -- a paragraph, ...: its first lines
end

-- Inserts a space request, or makes an earlier one cover it where a request
-- here would offer a page break between things that belong together (every
-- \Needspace is a place to break). At most 30 lines, well below a page.
local function request(out, lines)
  local n = #out
  local function held(k)  -- the lines of the request at out[k], or nil
    local s = out[k] and out[k].t == "RawBlock" and out[k].text:match("^\\Needspace{(%d+)\\baselineskip}")
    return s and tonumber(s)
  end
  local function is_raw(k, pattern)
    return out[k] and out[k].t == "RawBlock" and out[k].text:match(pattern)
  end
  -- right after a kept paragraph (request, paragraph, \nopagebreak): two
  -- lead-ins in a row; the paragraph's request grows
  if n >= 3 and is_raw(n, "^\\nopagebreak") and held(n - 2) then
    out[n - 2] = needspace(math.min(held(n - 2) + lines, 30))
    return
  end
  -- right after a label (request, label\nopagebreak), i.e. a hint that opens
  -- with a kept paragraph: the label's request covers both (it already counts
  -- the first lines of its content)
  if n >= 2 and is_raw(n, "\\nopagebreak$") and held(n - 1) then
    out[n - 1] = needspace(math.min(math.max(held(n - 1), lines + 2), 30))
    return
  end
  -- right after an exercise heading and the callouts that open the exercise:
  -- the heading's request grows, so heading and learning goals don't stay alone
  -- at the bottom of a page
  local k = n
  while k > 0 and out[k].t == "Div" do
    k = k - 1
  end
  if k >= 2 and out[k].t == "Header" and out[k].level == 2 and held(k - 1) then
    out[k - 1] = needspace(math.min(held(k - 1) + lines, 30))
    return
  end
  out:insert(needspace(lines))
end

-- In the HTML, a paragraph ending with ":" gets the class keep-next, which
-- printing from the browser keeps with what follows (theme.scss).
local function keep_next_html(blocks)
  local changed = false
  for i, b in ipairs(blocks) do
    if b.t == "Para" and blocks[i + 1] and pandoc.utils.stringify(b):match(":%s*$") then
      blocks[i] = pandoc.Div({ b }, pandoc.Attr("", { "keep-next" }))
      changed = true
    end
  end
  return changed and blocks or nil
end

local function Blocks(blocks)
  if FORMAT:match("html") then
    return keep_next_html(blocks)
  elseif not FORMAT:match("latex") then
    return nil
  end
  local out = pandoc.List()
  local skip = {}
  for i, b in ipairs(blocks) do
    if skip[i] then
      goto continue
    end
    local nxt = blocks[i + 1]
    -- \@afterheading after a kept block, as after a heading: no page break before
    -- what follows, and the flag is reset when the next paragraph starts
    if leads_on(b, nxt) then
      -- room for the last lines of the list and the start of what follows (a
      -- request there, e.g. of a table in the .indent block, moves here)
      local after = nxt.t == "RawBlock" and blocks[i + 2] or nxt
      local first = after.t == "Div" and after.content[1]
      if first and first.t == "Div" then
        -- the .indent block starts with a tabset (a Div here): its tab title
        -- requests 14 lines (pdf-preamble.tex), plus the lines of the subtask
        request(out, math.min(14 + item_lines(b.content[#b.content]), 30))
      else
        request(out, (take_needspace(after) or 7) + 3)
      end
      out:insert(pandoc.RawBlock("tex", "\\begingroup\\csname @endparpenalty\\endcsname=10000\\relax"))
      out:insert(b)
      out:insert(pandoc.RawBlock("tex", "\\endgroup\\csname @afterheading\\endcsname"))
      goto continue
    end
    if b.t == "Header" and b.level == 2 then
      -- an exercise heading stays with the callouts that open the exercise: the
      -- learning goals and a group or bonus callout before them, ~5 lines each
      -- (callouts are Divs here, Quarto renders them later)
      local n = 0
      while blocks[i + n + 1] and blocks[i + n + 1].t == "Div" do
        n = n + 1
      end
      out:insert(needspace(5 * (1 + math.max(n, 1))))
    else
      local lines, replaces = kept_with_next(b, blocks[i + 1])
      if lines then
        skip[i + 1] = replaces
        request(out, lines)
        out:insert(b)
        out:insert(pandoc.RawBlock("tex", "\\nopagebreak\\csname @afterheading\\endcsname"))
        goto continue
      end
    end
    out:insert(b)
    ::continue::
  end
  return out
end

-- 3. Formulas in the HTML
--
-- Commands that MathJax doesn't know.
-- MathJax shows such a command as red raw TeX, without an error, while the PDF
-- may accept it. The render of the HTML stops with the command, the formula and
-- what to write instead. The list holds what the LaTeX sources of the lectures
-- use (tested against MathJax 4.1.3); latex-math's \hdots is mapped in header.qmd.
local mathjax_lacks = {
  scalebox = "drop it", resizebox = "drop it", rotatebox = "drop it", centering = "drop it",
  vspace = "a row end with space, \\\\[1ex]", smallskip = "a row end with space, \\\\[1ex]",
  medskip = "a row end with space, \\\\[1ex]", bigskip = "a row end with space, \\\\[1ex]",
  hfill = "\\quad or \\qquad", intertext = "end the align*, write the text, start a new align*",
  emph = "\\textit{...}", mathbbm = "latex-math's \\I or \\mathbb", mathclap = "\\smash{...}",
  coloneqq = ":=", eqqcolon = "=:", nicefrac = "\\frac{...}{...} or a/b",
}
local mathjax_lacks_env = { dcases = "cases" }

-- A raw \begin{align*} ... is a formula too: Pandoc reads it as a raw block or a
-- raw inline, in the format "latex" or "tex".
local display_envs = { align = true, equation = true, gather = true, multline = true,
  flalign = true, alignat = true, eqnarray = true }

local function is_tex(format)
  return format == "latex" or format == "tex"
end

local function is_display_env(text)
  local env = text:match("^%s*\\begin{(%a+)%*?}")
  return env ~= nil and display_envs[env] == true
end

local function check_math(el)
  if not (FORMAT:match("html") and (el.t == "Math" or (is_tex(el.format) and is_display_env(el.text)))) then
    return nil
  end
  local function stop(what, instead)
    assert(false, "\n\nThe HTML can't show " .. what .. ": MathJax doesn't know it and would show it as"
      .. " red raw TeX (SHEET_CONTRACT.md, M2). Write instead: " .. instead .. ". In the formula:\n  "
      .. el.text:gsub("%s+", " "):sub(1, 300) .. "\n")
  end
  for cmd in el.text:gmatch("\\(%a+)") do
    if mathjax_lacks[cmd] then
      stop("\\" .. cmd, mathjax_lacks[cmd])
    end
  end
  for env in el.text:gmatch("\\begin{(%a+)%*?}") do
    if mathjax_lacks_env[env] then
      stop("the environment " .. env, mathjax_lacks_env[env])
    end
  end
end

-- the three passes, in this order: Quarto runs the filters of a returned list
-- one after the other
return {
  { Div = Div, Para = Para, Plain = Para, Proof = Proof },
  { Table = Table, Blocks = Blocks },
  { Math = check_math, RawInline = check_math, RawBlock = check_math },
}
