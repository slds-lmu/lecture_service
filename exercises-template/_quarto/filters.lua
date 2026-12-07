-- filters.lua
--
-- Lua filters of the exercise sheets, in two passes (the list at the end):
--
-- 1. The block types of the exercise sheets (README.md#layout):
--
--   ::: {.sol}     Solution of the preceding subtask. Kept only with the
--                  "solution" profile; collapsible in HTML (<details> with a
--                  "Solution" summary), labeled and marked by a vertical line
--                  on the left in PDF.
--   ::: {.indent}  Generated content of the preceding subtask: notebook embeds
--                  (Quarto inserts {{< embed >}} before Pandoc parses the
--                  document, without the shortcode's indentation, so an embed
--                  always ends a list item) and figure chunks (kept in the
--                  frame for the PDF page breaks), plus whatever of the
--                  subtask follows them.
--   ::: {.hint}    Hint, written where it belongs (inside a subtask: indented
--                  3 spaces like the subtask's other content). Collapsible in
--                  HTML, expanded in PDF, in both profiles. Label "Hint", or
--                  the label attribute: ::: {.hint label="Hint: Useful libraries"}
--
--    .sol and .indent start at the beginning of the line and are indented by
--    one list level: in HTML by theme.scss, in PDF by the environments
--    solution-block and indent-block in pdf-preamble.tex. In PDF, the label of
--    a solution or hint is kept with the first lines of its content
--    (needspace, loaded in pdf-preamble.tex).
--
--    A line starting with #, ##, ### inside a paragraph (a tab title or
--    heading without a blank line before it) stops the render.
--
-- 2. Page breaks in the PDF (HTML output is not affected): requires free
--    vertical space (via \needspace, loaded in pdf-preamble.tex) in front of
--    blocks that must not be separated from what follows them, among them the
--    exercise headings. The tab titles of flattened panel-tabsets are handled
--    in pdf-preamble.tex via a LaTeX cmd hook, because Quarto generates them
--    only after the Lua filters have run.

local function latex_env(div, env)
  return {
    pandoc.RawBlock("latex", "\\begin{" .. env .. "}"),
    div,
    pandoc.RawBlock("latex", "\\end{" .. env .. "}")
  }
end

-- first block from position i on, skipping raw HTML such as </summary> (both passes)
local function next_significant(blocks, i)
  for j = i, #blocks do
    local c = blocks[j]
    if not (c.t == "RawBlock" and c.format:match("html")) then
      return c
    end
  end
  return nil
end

-- room for a label and the start of what follows it: a code chunk or any Div
-- (tabset, embed, callout) follows: the label plus a tab heading's own
-- 14-line requirement; plain text follows: the label plus a few lines suffice
local function label_lines(nxt)
  if nxt and (nxt.t == "Div" or nxt.t == "CodeBlock") then
    return 16
  end
  return 6
end

-- label, then content: in HTML as <details> with the label as <summary>; in
-- PDF the label is raw LaTeX, preceded by the request to keep it with the
-- first lines of the content. Strict \Needspace: it breaks only if the space
-- is really missing; \needspace would offer a cheap break in front of every
-- label, which LaTeX also takes on pages with room left. \nopagebreak after
-- the label: inside a solution frame, where \Needspace does nothing
-- (pdf-preamble.tex), it alone keeps the label with what follows.
local function collapsible(label, content)
  local blocks = pandoc.Blocks({})
  if FORMAT:match("latex") then
    local lines = label_lines(next_significant(content, 1))
    blocks:insert(pandoc.RawBlock("latex", "\\Needspace{" .. lines .. "\\baselineskip}"))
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

-- A tab title or heading needs a blank line before it. Without one, Pandoc
-- reads "### Python" as text of the paragraph above (in HTML and PDF) and the
-- tab is silently missing; stop the render instead. (Not after an embed:
-- Quarto pastes the cells in as blocks, so a title right below one is fine.)
-- assert, not error(): Quarto replaces error() by a log line that doesn't stop.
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
    -- Not ".solution" (Quarto reserves that class for proofs), and the
    -- profile is checked here: a content-visible div made by this filter
    -- would come too late, Quarto evaluates those before user filters.
    if not quarto.project.profile:includes("solution") then
      return {}
    end
    local blocks = collapsible(pandoc.Strong({ pandoc.Str("Solution") }), div.content)
    if FORMAT:match("latex") then
      -- the space request goes in front of the frame: inside the mdframed box
      -- a break right at the frame's start would leave the start of the
      -- vertical line alone at the bottom of a page
      local needspace = blocks:remove(1)
      div.content = blocks
      local env = latex_env(div, "solution-block")
      table.insert(env, 1, needspace)
      return env
    end
    div.content = blocks
    return div
  end
  if div.classes:includes("hint") then
    -- the label may contain Markdown (e.g. `code`); any input is safe here
    local label = pandoc.utils.blocks_to_inlines(pandoc.read(div.attributes.label or "Hint", "markdown").blocks)
    div.content = collapsible(pandoc.Emph(label), div.content)
    return div
  end
  if div.classes:includes("indent") and FORMAT:match("latex") then
    return latex_env(div, "indent-block")
  end
end

-- 2. Page breaks

-- Every space request is the strict \Needspace: it breaks only if the space
-- is really missing. \needspace would offer a cheap break in front of the
-- block, which LaTeX also takes on pages with room left (the PDFs have
-- \raggedbottom).
local function needspace(lines)
  return pandoc.RawBlock("tex", "\\Needspace{" .. lines .. "\\baselineskip}")
end

-- Pandoc writes pipe tables as longtable, which breaks between any two
-- rows; require enough space for the whole table so small tables (the
-- typical hand-computation tables of the sheets) stay on one page.
local function Table(t)
  if FORMAT:match 'latex' then
    local nrows = 0
    for _, body in ipairs(t.bodies) do
      nrows = nrows + #body.body
    end
    if nrows <= 10 then
      return { needspace(nrows + 5), t }
    end
  end
end

-- Display math written as its own block (a blank line before it): LaTeX
-- starts a new paragraph with it, i.e. an empty line above the formula, and
-- may break the page between the line that leads to it and the formula. In
-- the PDF it is therefore appended to the paragraph before it, as LaTeX
-- authors write it.
-- Pandoc reads a raw \begin{align*} ... either as a raw block or as a
-- paragraph holding a raw inline, in the format "latex" or "tex".
local display_envs = { align = true, equation = true, gather = true, multline = true,
  flalign = true, alignat = true, eqnarray = true }

local function is_tex(format)
  return format == "latex" or format == "tex"
end

local function is_display_env(text)
  local env = text:match("^%s*\\begin{(%a+)%*?}")
  return env ~= nil and display_envs[env] == true
end

local function display_inlines(block)
  if block.t == "RawBlock" and is_tex(block.format) and is_display_env(block.text) then
    return { pandoc.RawInline("latex", block.text) }
  elseif block.t == "Para" then
    local has_math = false
    for _, inline in ipairs(block.content) do
      if (inline.t == "Math" and inline.mathtype == "DisplayMath")
          or (inline.t == "RawInline" and is_tex(inline.format) and is_display_env(inline.text)) then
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

-- A short caption-like line directly above a code chunk ("Inspect",
-- "Get data", "Train and evaluate", ...) belongs to that chunk: request
-- the space in front of the label, not just in front of the code block
-- (the Shaded hook in pdf-preamble.tex alone would orphan the label).
local function is_code_like(block)
  return block.t == "CodeBlock"
    or (block.t == "Div"
        and (block.classes:includes("cell")
             or block.classes:includes("quarto-embed-nb-cell")))
end

-- the space request a block starts with (a Div: a hint's label, a table in an
-- .indent block; a list: the same in its first item), removed from it; the
-- caller requests more in front of what leads into the block. (Inner block
-- lists are processed first, so their requests are already in place.)
local function take_needspace(block)
  local content = block and ((block.t == "Div" and block.content)
    or ((block.t == "OrderedList" or block.t == "BulletList") and block.content[1]))
  local first = content and content[1]
  local n = first and first.t == "RawBlock" and first.text:match("^\\Needspace{(%d+)\\baselineskip}")
  if n then
    content:remove(1)
    return tonumber(n)
  end
  return nil
end

local function is_list(block)
  return block.t == "OrderedList" or block.t == "BulletList"
end

-- A list followed by an .indent block (a subtask and its embed, figure or task
-- code; pass 1 has turned the block into \begin{indent-block}), or a list
-- whose last item ends with ":" ("Sketch it:" and a figure): no page break
-- after the list. The end of a list offers one (\@endparpenalty), the start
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

-- Paragraphs kept with the block after them: the space for both is requested
-- in front of the paragraph, and no page break comes after it.
-- - any paragraph followed by a hint (the subtask's text and its hint)
-- - a paragraph that leads into what follows ("Prepare the data as follows:",
--   ending with ":"): with whatever follows
-- - a short caption-like line ("Get data"): with code or a tabset of embeds
-- Returns the lines to request, or nil. A block that brings its own request
-- (a hint, a table) gives it up for a larger one in front of the paragraph;
-- a request that stands before the next block is skipped (second value).
local function kept_with_next(b, nxt)
  if not (b.t == "Para" or b.t == "Plain") or not nxt then
    return nil
  end
  if nxt.t == "Div" and nxt.classes:includes("hint") then
    return (take_needspace(nxt) or 6) + 3
  end
  local text = pandoc.utils.stringify(b)
  local leadin = text:match(":%s*$") ~= nil
  local caption = #text > 0 and #text < 80 and not text:match("[%.%?!:]%s*$")
  if not (leadin or caption) then
    return nil
  end
  if is_code_like(nxt) then
    return 8
  elseif nxt.t == "Div" then  -- e.g. a tabset: its tab title requests 14 lines
    return 17
  elseif not leadin then
    return nil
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

-- Inserts a space request; right after a kept paragraph (needspace, para,
-- \nopagebreak) the request of that paragraph grows instead: a request
-- between them would offer a page break there (two lead-ins in a row).
-- At most 30 lines, i.e. well below a page.
local function request(out, lines)
  local n = #out
  local held = n >= 3 and out[n].t == "RawBlock" and out[n].text:match("^\\nopagebreak")
    and out[n - 2].t == "RawBlock" and out[n - 2].text:match("^\\Needspace{(%d+)\\baselineskip}")
  if held then
    out[n - 2] = needspace(math.min(tonumber(held) + lines, 30))
  else
    out:insert(needspace(lines))
  end
end

local function Blocks(blocks)
  if FORMAT:match 'html' then
    return keep_next_html(blocks)
  elseif not FORMAT:match 'latex' then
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
    if display and prev and prev.t == "Para" then
      prev.content:insert(pandoc.SoftBreak())
      prev.content:extend(display)
      goto continue
    end
    if leads_on(b, next_significant(blocks, i + 1)) then
      -- room for the last lines of the list and the start of what follows (a
      -- request there, e.g. of a table in the .indent block, moves here)
      local nxt = next_significant(blocks, i + 1)
      local after = nxt.t == "RawBlock" and blocks[i + 2] or nxt
      request(out, (take_needspace(after) or 7) + 3)
      out:insert(pandoc.RawBlock("tex", "\\begingroup\\csname @endparpenalty\\endcsname=10000\\relax"))
      out:insert(b)
      out:insert(pandoc.RawBlock("tex", "\\endgroup\\csname @nobreaktrue\\endcsname"))
      goto continue
    end
    if b.t == "Header" and b.level == 2 then
      -- an exercise heading stays with the callouts that open the exercise: the
      -- learning goals and a lecture-group or bonus callout before them, ~5 lines
      -- each (callouts are Divs here, Quarto renders them later)
      local n = 0
      while blocks[i + n + 1] and blocks[i + n + 1].t == "Div" do
        n = n + 1
      end
      out:insert(needspace(5 * (1 + math.max(n, 1))))
    elseif b.t == "Para" or b.t == "Plain" then
      local lines, replaces = kept_with_next(b, blocks[i + 1])
      if lines then
        skip[i + 1] = replaces
        request(out, lines)
        out:insert(b)
        out:insert(pandoc.RawBlock("tex", "\\nopagebreak\\csname @nobreaktrue\\endcsname"))
        goto continue
      end
    end
    out:insert(b)
    ::continue::
  end
  return out
end

-- the two passes, in this order: Quarto runs the filters of a returned list
-- one after the other
return {
  { Div = Div, Para = Para, Plain = Para },
  { Table = Table, Blocks = Blocks },
}
