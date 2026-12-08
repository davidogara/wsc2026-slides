-- Split the bibliography (#refs) across several slides so each page fits.
-- Pandoc normally runs citeproc after all filters, so this filter runs it
-- itself and then suppresses the later pass. Set `refs-per-slide` in the
-- document metadata to change how many entries go on each slide (default 8).

function Pandoc(doc)
  doc = pandoc.utils.citeproc(doc)
  doc.meta['suppress-bibliography'] = true
  local per_slide = tonumber(pandoc.utils.stringify(doc.meta['refs-per-slide'] or '')) or 8
  local out = pandoc.List()
  local heading = nil

  for _, blk in ipairs(doc.blocks) do
    if blk.t == 'Header' then
      heading = blk
    end
    if blk.t == 'Div' and blk.identifier == 'refs' and heading ~= nil then
      local entries = blk.content
      local first = pandoc.List()
      for i = 1, math.min(per_slide, #entries) do first:insert(entries[i]) end
      blk.content = first
      out:insert(blk)
      -- Each later chunk gets its own slide with a continuation heading.
      for start = per_slide + 1, #entries, per_slide do
        local chunk = pandoc.List()
        for i = start, math.min(start + per_slide - 1, #entries) do chunk:insert(entries[i]) end
        local title = pandoc.List(heading.content):clone()
        title:insert(pandoc.Space())
        title:insert(pandoc.Str('(cont.)'))
        -- Quarto marks the first references slide smaller/scrollable; match it.
        local classes = pandoc.List(heading.classes):clone()
        for _, c in ipairs({'smaller', 'scrollable'}) do
          if not classes:includes(c) then classes:insert(c) end
        end
        out:insert(pandoc.Header(heading.level, title, pandoc.Attr('', classes)))
        out:insert(pandoc.Div(chunk, pandoc.Attr('', blk.classes, blk.attributes)))
      end
    else
      out:insert(blk)
    end
  end

  doc.blocks = out
  return doc
end
