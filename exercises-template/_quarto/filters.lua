-- filters.lua
--
-- Lua filters of the exercise sheets. SHEET_CONTRACT.md specifies the sheets they
-- support; its section 7 lists what they guarantee. Three passes (the list at the end):
--
-- 1. The block types (contract L1):
--   ::: {.sol}     solution of the preceding subtask; kept only with the "solution"
--                  profile. HTML: <details> with a "Solution" summary; PDF: the
--                  frame solution-block of pdf-preamble.tex.
--   ::: {.hint}    hint; in both profiles. HTML: <details> with the label "Hint"
--                  (or the label attribute); PDF: the label, then the hint.
--   ::: {.indent}  embeds, images and included tables of a subtask (contract T3); PDF: the
--                  list environment indent-block of pdf-preamble.tex.
--   A line starting with # inside a paragraph stops the render.
--
-- 2. Page breaks in the PDF: space requests (\Needspace, pdf-preamble.tex) in front
--    of what must not be separated from what follows it (contract, section 7). Tab
--    titles are handled in pdf-preamble.tex: Quarto makes them only after the
--    filters. In the HTML, a paragraph ending with ":" is kept with what follows
--    when printed (class keep-next, theme.scss).
--
-- 3. Formulas in the HTML: a command MathJax doesn't know stops the render;
--    ":" and \mid get \nobreak around them (for the line breaks of mathjax.html).

local function latex_env(div, env)
  return {
    pandoc.RawBlock("latex", "\\begin{" .. env .. "}"),
    div,
    pandoc.RawBlock("latex", "\\end{" .. env .. "}")
  }
end

-- first block from position i on, skipping raw HTML such as </summary>
local function next_significant(blocks, i)
  for j = i, #blocks do
    local c = blocks[j]
    if not (c.t == "RawBlock" and c.format:match("html")) then
      return c
    end
  end
  return nil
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
-- such as a tabset: the label plus a tab title's 14 lines; text: a few lines).
-- \nopagebreak after the label: inside a solution frame, where \Needspace does
-- nothing (pdf-preamble.tex), it alone keeps the label with what follows.
local function collapsible(label, content)
  local blocks = pandoc.Blocks({})
  if FORMAT:match("latex") then
    local nxt = next_significant(content, 1)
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

-- A tab title or heading needs a blank line before it (contract C4). Without
-- one, Pandoc reads "### Python" as text of the paragraph above and the tab is
-- silently missing; stop the render instead. (Not after an embed: Quarto pastes
-- the cells in as blocks.) assert, not error(): Quarto turns error() into a log
-- line that doesn't stop the render.
local function Para(para)
  local inl = para.content
  for i = 2, #inl - 1 do
    if inl[i - 1].t == "SoftBreak" and inl[i].t == "Str" and inl[i].text:match("^#+$")
        and inl[i + 1].t == "Space" then
      assert(false, "\n\nA line starting with # inside a paragraph: a heading or tab title needs a"
        .. " blank line before it (if the # is text, move it away from the start of the line):\n  "
        .. pandoc.utils.stringify(para) .. "\n")
    end
  end
end

local function Div(div)
  if div.classes:includes("sol") then
    -- the profile is checked here: a content-visible div made by this filter would
    -- come too late, Quarto evaluates those before user filters
    if not quarto.project.profile:includes("solution") then
      return {}
    end
    local blocks = collapsible(pandoc.Strong("Solution"), div.content)
    if FORMAT:match("latex") then
      -- the space request goes in front of the frame: inside it, a break right
      -- at its start would leave the start of the line alone at the bottom of a page
      local request = blocks:remove(1)
      div.content = blocks
      local env = latex_env(div, "solution-block")
      table.insert(env, 1, request)
      return env
    end
    div.content = blocks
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
  -- The tables get none; the div gets one for the longest table.
  if FORMAT:match("latex") and (div.attributes["layout-ncol"] or div.attributes["layout-nrow"]
      or div.attributes["layout"]) then
    local rows = 0
    div = div:walk({
      Table = function(t)
        t.attributes["sheet-layout"] = "1"
        local n = 0
        for _, body in ipairs(t.bodies) do
          n = n + #body.body
        end
        rows = math.max(rows, n)
        return t
      end
    })
    if rows > 0 and rows <= 10 then
      return { needspace(rows + 5), div }
    end
    return div
  end
end

-- 2. Page breaks

-- Pandoc writes pipe tables as longtable, which breaks between any two rows;
-- a table of up to 10 rows requests the space for all of them.
local function Table(t)
  if FORMAT:match("latex") then
    if t.attributes["sheet-layout"] then  -- side by side: Div has requested the space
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

-- Display math written as its own block (a blank line before it): LaTeX would
-- start a new paragraph with it (an empty line above the formula) and may break
-- the page between the line that leads to it and the formula. In the PDF it is
-- appended to the paragraph before it, as LaTeX authors write it. Pandoc reads a
-- raw \begin{align*} ... as a raw block or as a paragraph holding a raw inline,
-- in the format "latex" or "tex".
local display_envs = { align = true, equation = true, gather = true, multline = true,
  flalign = true, alignat = true, eqnarray = true }

local function is_tex(format)
  return format == "latex" or format == "tex"
end

local function is_display_env(text)
  local env = text:match("^%s*\\begin{(%a+)%*?}")
  return env ~= nil and display_envs[env] == true
end

local function is_display(inline)
  return (inline.t == "Math" and inline.mathtype == "DisplayMath")
    or (inline.t == "RawInline" and is_tex(inline.format) and is_display_env(inline.text))
end

-- the inlines of a block that holds only display math, else nil
local function display_inlines(block)
  if block.t == "RawBlock" and is_tex(block.format) and is_display_env(block.text) then
    return { pandoc.RawInline("latex", block.text) }
  elseif block.t == "Para" then
    local has_math = false
    for _, inline in ipairs(block.content) do
      if is_display(inline) then
        has_math = true
      elseif inline.t ~= "Space" and inline.t ~= "SoftBreak" then
        return nil
      end
    end
    if has_math then
      return block.content
    end
  end
  return nil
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
-- in front of the paragraph, and no page break comes after it. Not before
-- display math, which Blocks appends to the paragraph. Returns the lines to
-- request, or nil; true as second value if the request of the next block (a
-- table's) is replaced by this one.
local function kept_with_next(b, nxt)
  if not ((b.t == "Para" or b.t == "Plain") and nxt) or display_inlines(nxt) then
    return nil
  end
  if nxt.t == "Div" and nxt.classes:includes("hint") then
    return (take_needspace(nxt) or 6) + 3  -- the hint's label request moves here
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
    if nxt.text:match("^\\begin{indent%-block}") then
      return 10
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
    local display = display_inlines(b)
    local prev = out[#out]
    if display and prev and prev.t == "Para" and not is_display(prev.content[#prev.content] or {}) then
      -- (after a paragraph that ends with display math, a second formula stays
      -- its own display: merged, the two would be set without space between them)
      prev.content:insert(pandoc.SoftBreak())
      prev.content:extend(display)
      goto continue
    end
    local nxt = next_significant(blocks, i + 1)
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

-- position of the } that closes the group opened at i
local function group_end(text, i)
  local depth = 0
  while i <= #text do
    local c = text:sub(i, i)
    if c == "\\" then
      i = i + 1
    elseif c == "{" then
      depth = depth + 1
    elseif c == "}" then
      depth = depth - 1
      if depth == 0 then
        return i
      end
    end
    i = i + 1
  end
  return nil
end

-- MathJax breaks a formula that is much wider than the text column at its
-- relations (mathjax.html), and ":" and \mid count as relations: {f : f(x) = ...}
-- would be broken right after "{f", P(y \mid x) after "y". \nobreak around them
-- keeps them where they are. Left alone: the argument of \text{...} and the like,
-- of \label, \color, ..., an environment's name and its column spec (array's
-- {c:c}); \: is a space.
local verbatim_arg = { mbox = true, operatorname = true, label = true, ref = true, eqref = true,
  color = true, textcolor = true, colorbox = true, href = true, url = true, begin = true, ["end"] = true }

local function nobreak_separators(text)
  local out, i = {}, 1
  while i <= #text do
    local c = text:sub(i, i)
    local piece, len = c, 1
    if c == "\\" then
      local name = text:match("^%a+", i + 1)
      local open = name and (name:match("^text") or verbatim_arg[name])
        and text:match("^%s*(){", i + 1 + #name)
      local close = open and group_end(text, open)
      if close and name == "begin" then  -- and the column spec, if any
        local spec = text:match("^%s*(){", close + 1)
        close = spec and group_end(text, spec) or close
      end
      if close then
        len = close - i + 1
        piece = text:sub(i, close)
      elseif name == "mid" then
        len = 4
        piece = "\\nobreak\\mid\\nobreak "
      else
        len = name and #name + 1 or 2
        piece = text:sub(i, i + len - 1)
      end
    elseif c == ":" then
      piece = "\\nobreak:\\nobreak "
    end
    out[#out + 1] = piece
    i = i + len
  end
  return table.concat(out)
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
  if el.text:find(":", 1, true) or el.text:find("\\mid", 1, true) then
    el.text = nobreak_separators(el.text)
    return el
  end
end

-- the three passes, in this order: Quarto runs the filters of a returned list
-- one after the other
return {
  { Div = Div, Para = Para, Plain = Para },
  { Table = Table, Blocks = Blocks },
  { Math = check_math, RawInline = check_math, RawBlock = check_math },
}
