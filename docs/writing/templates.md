---
layout: single
title: "Templates"
permalink: /writing/templates/
sidebar:
  nav: "main"
toc: true
---

VimStar ships with several templates for exporting Markdown files into various formats: 

- Article/Handout
- Business Letter
- Book
- Beta Readers Book
- Report
- Submission Format
- Planner Page 

More templates are planned; if you have an idea for a template, [submit an issue](https://github.com/sez11a/VimStar/issues) for it. 

To make these work, install [Typst](https://typst.app/open-source/#download) and [Pandoc](https://pandoc.org). The templates are formatted via Typst, and Pandoc handles the conversions from Markdown to Typst to PDF.  

# Customizing Templates

You can override any built-in template without modifying the VimStar installation. 

1. **Create a directory** for your custom templates (anywhere you like):
   ```bash
   mkdir -p ~/.VimStar/user-templates
   ```

2. **Tell VimStar where to find them** by adding this to your `vimstar-user.lua`:
   ```lua
   vim.g.vimstar_user_templates = "~/.VimStar/user-templates"
   ```

3. **Mirror the default structure** under that directory and place your customized versions:
   ```
   ~/.VimStar/user-templates/
   ├── typst/
   │   ├── book.typ
   │   ├── report.typ
   │   └── ...
   └── odt/
       ├── shunn-modern-reference.odt
       └── shunn-frontmatter.lua
   ```

When you run a template command (e.g., `<Space>pp`), VimStar checks your custom directory first. If a custom version exists, it uses that; otherwise it falls back to the built-in template. The `user-templates/` directory is git-ignored so your changes are never overwritten by `git pull`.

You can put the custom directory anywhere — `~/my-templates`, `/shared/team-templates`, etc. Point `vim.g.vimstar_user_templates` at it, and you're ready to go.

# Using Templates 

Templates format your Markdown document in useful ways. Type one command in VimStar, and your Markdown file is turned into an article, formatted for submission to a publication, formatted for use with a paper-based planner, or laid out as a paperback book. You write your Markdown as you would any Markdown file; the only difference is in the YAML headers. 

Exporting your Markdown file to a PDF using the templates requires using the `<Space>p` (Print Controls) menu. Commands for the various templates appear there. Note that if you're using images in your Markdown files, before exporting via a template, change the working directory to the location of the currently open file with `<Space>kl`. After a successful PDF export, VimStar opens the new PDF immediately. HTML and ODT exports don't open a viewer. On Linux and macOS, VimStar detects the open viewer by checking running processes; on Windows it can't detect it and always opens a new viewer.

By default, VimStar uses the default PDF viewer on your system. If you wish, you can hard code the PDF viewer you want in `vimstar-user.lua`: 

```lua
vim.g.vimstar_pdf_viewers = {
  linux = "zathura",
}
```

# YAML Header Snippets

Rather than typing out an entire YAML header from memory, VimStar ships with snippets that insert a pre-filled header for each template. Start typing a trigger in an empty Markdown file, select it from the completion menu, and the whole front matter appears with placeholder values. Tab through the placeholders to fill in your own details; each tab moves you to the next field, and the final tab places your cursor in the body of the document.

| Trigger | Template | Fields |
| ------- | -------- | ------ |
| `yaml-article` | Article/Handout | `title`, `subtitle`, `author`, `body-font`, `heading-font` |
| `yaml-letter` | Business Letter | `date`, `from-name`, `from-address-1`, `from-address-2`, `to-company-name`, `to-name`, `to-address-1`, `to-address-2`, `salutation`, `complimentary-close` |
| `yaml-book` | Book | `title`, `subtitle`, `author`, `copyright-holder`, `dedication`, `isbn`, `body-font`, `heading-font` |
| `yaml-beta-readers` | Beta Readers Book | `title`, `subtitle`, `author`, `copyright-holder`, `dedication`, `isbn`, `paper`, `body-font`, `heading-font` |
| `yaml-report` | Report | `title`, `subtitle`, `author`, `left-header`, `right-header`, `paper`, `body-font`, `heading-font`, `body-size` |
| `yaml-submission` | Submission Format | `title`, `author`, `surname`, `shorttitle`, `wordcount`, `name`, `address`, `city`, `phone`, `email`, `affiliation` |
| `yaml-planner` | Planner Page | `title`, `subtitle`, `author`, `body-font`, `heading-font` |

# Article/Handout 

This, along with the planner, is the simplest template. At the top of your Markdown file, place a YAML header containing these fields: 

```markdown
---
title: Your Title
subtitle: Your Subtitle
author: Firstname Lastname
body-font: "Libertinus Serif"
heading-font: "Libertinus Sans"
---

The rest of your Markdown file goes here. Use headings and other Markdown features normally. 
```

The optional `body-font` header sets the serif font used for the body text and the title block. The optional `heading-font` header sets the sans font used for the headings (levels 1-4). Both are used only by the Typst export; you can leave them out of the YAML header entirely if you prefer the defaults.

If you leave a header out or name a font that isn't installed on the computer doing the compilation, the template walks down a fallback list of common, cross-platform fonts (Windows, macOS, and Linux) and uses the first one it can find, so the PDF always renders with a sensible typeface. If you set a font that is installed, it takes precedence over the built-in defaults. Note that Typst shows warnings when fonts aren't installed; these are normal and don't affect the PDF output.

When you're ready to produce your article or handout, in Normal mode hit `<Space>pp`. It produces a document suitable as an article or handout: 

![The article/handout is a basic format with a title, subtitle, author, headings, and page numbers.](/assets/images/article-screenshot.png)

# Business Letter

The business letter template formats your Markdown file as a simple business letter on US-Letter paper. The body of the letter is just the text of your Markdown document; all of the letterhead, addressing, salutation, and signature details come from YAML headers:

```markdown
---
date: "September 9, 2026"
from-name: "Jane Doe"
from-address-1: "123 Main Street"
from-address-2: "Springfield, IL 62701"
to-company-name: "Acme Corporation"
to-name: "John Smith"
to-address-1: "456 Oak Avenue"
to-address-2: "Chicago, IL 60601"
salutation: "Dear Mr. Smith"
complimentary-close: "Sincerely"
---

Thank you for taking the time to review my application. I look forward to hearing from you.

Please contact me if you need any further information.
```

This produces the classic business-letter layout:

![The letter template creates a business letter.](/assets/images/letter-screenshot.png)

To use it, hit `<Space>pl`. Note that you can write the date in any way you like-—-`date` is just a string-—-and any field you leave out is skipped, so minimalist letters with fewer headers render fine. 

# Planner Page 

The Planner Page template takes the exact same YAML headers as the Article/Handout, including the optional `body-font` and `heading-font` typefaces, but it lays out the page horizontally in a booklet format: 

![The planner page is suitable for cutting in half and inserting into a planner.](/assets/images/planner-screenshot.png)

This way, you can cut the page in half or fold it and stick it in your paper-based planner. To use the planner page, use `<Space>pe`. 

# Book 

The book template formats your document as a digest-sized paperback book. If you are a writer who self-publishes your work, you could write your entire novel in VimStar, use this template to lay it out, and upload it to Amazon, IngramSpark, Lulu, or any other self-publishing platform. 

The book template accepts the same YAML headers as the Article/Handout (`title`, `subtitle`, `author`), with optional headers for an alternate copyright holder, the dedication, the ISBN, and the book typefaces: 

```markdown
---
title: "My Great Book"
subtitle: "A Story of Greatness"
author: "Dude Dud"
copyright-holder: "Publisher Name"
dedication: "For my family, who endured the writing process."
isbn: "978-1234567890"
body-font: "Libertinus Serif"
heading-font: "Libertinus Sans"
---

# Chapter One

The rest of your Markdown file goes here. Each level-1 heading begins a new chapter.
```

The dedication, if present, appears on its own page after the copyright page. The ISBN, if present, appears on the copyright page. If `copyright-holder` is provided, it is used instead of `author` on the copyright page.

`body-font` sets the serif font used for the body text.

`heading-font` sets the sans font used for the chapter headings (level 1), the sub-headings (levels 2–4), the figure captions, and the running header.

Both are optional. The value is the name of a font installed on the computer doing the compilation. If you leave a header out or name a font that isn't installed there, the template walks down a fallback list of common, cross-platform fonts (Windows, macOS, and Linux) and uses the first one it can find, so the PDF always renders with a sensible typeface. If you set a font that is installed, it takes precedence over the built-in defaults. Note that Typst shows warnings when fonts aren't installed; these are normal and don't affect the PDF output.

![The book template formats your Markdown file as a paperback book.](/assets/images/book-screenshot.png)

# Beta Readers Book

The Beta Readers Book template formats your document for beta readers of a book in progress. It uses the same layout as the book template, so your document still gets a title page, copyright page, dedication, and table of contents, and every level-1 heading starts a new chapter. The difference is the page setup: the book page itself (digest-sized, 5.5 × 8.5 in) is centered on a larger page (letter or A4, per the `paper` header, which defaults to US Letter), with large margins all around for beta readers to add margin notes.

The Beta Readers Book template accepts the same YAML headers as the book template, plus the optional `paper` header from the report template:

```markdown
---
title: "My Great Book"
subtitle: "A Story of Greatness"
author: "Dude Dud"
copyright-holder: "Publisher Name"
dedication: "For my family, who endured the writing process."
isbn: "978-1234567890"
paper: "us-letter"
body-font: "Libertinus Serif"
heading-font: "Libertinus Sans"
---

# Chapter One

The rest of your Markdown file goes here. Each level-1 heading begins a new chapter.
```

The optional `paper` header sets the page size. Use `us-letter` for US Letter or `a4` for A4; if you leave it out, the template uses US Letter.

When you're ready to send your manuscript out to beta readers, hit `<Space>pv`. It produces a centered page with large margins, ready for margin notes.

# Report

The report template formats your Markdown file as a formal document: an RFP response, a white paper, or any other report you need to deliver on letter or A4 paper. It opens with a title page, followed by a front matter section with a table of contents. The main body then begins on a new page with a running header and every level-1 heading starting a new chapter, set off by a horizontal rule.

The report accepts the same `title`, `subtitle`, and `author` headers as the other templates, plus headers specific to the report layout:

```markdown
---
title: "Project Phoenix"
subtitle: "Response to Request for Proposal RFP-2026-014"
author: "Jane Doe"
left-header: "Project Phoenix"
right-header: "RFP-2026-014"
paper: "us-letter"
body-font: "Libertinus Serif"
heading-font: "Libertinus Sans"
body-size: "12pt"
---

# Introduction

The rest of your Markdown file goes here. Each level-1 heading begins a new chapter.
```

The optional `left-header` and `right-header` headers set the text printed on the left and right sides of the running header. They are suppressed on each chapter's opening page.

The optional `paper` header sets the page size. Use `us-letter` for US Letter or `a4` for A4; if you leave it out, the template uses A4.

The optional `body-size` header sets the body text size, using a Typst dimension value such as `11pt` or `14pt` (default: 12pt). Use it when your report needs a body text size other than the default.

`body-font` sets the serif font used for the body text, and `heading-font` sets the sans font used for the headings, the running header, and the figure captions. Both are optional and follow the same fallback behavior as the other templates.

The template sets the heading sizes itself. Level 1 headings (chapters) start at 20pt, level 2 headings (sections) at 16pt, level 3 headings (subsections) at 12pt, and level 4 headings (sub-subsections) at 10pt.

Level 3 headings are set in small caps, using the `heading-font`. Small caps are enabled with the OpenType `smcp` feature, so they appear when the chosen heading font includes small caps glyphs; fonts that do not include them render the heading in ordinary capital letters.

When you're ready to produce your report, hit `<Space>pr`.

# Submission Format

If you're a writer who submits stories for publication, this template can format your story for you perfectly. It needs a lot more metadata to do that, in the form of these YAML headers: 

```markdown 
---
title: "A Great Story"
author: "Dude Dud"
surname: "Dud"
shorttitle: "Story"
wordcount: "about 12,000 words"
name: "Dudeness M. Dud"
address: "123 Main Street"
city: "Anywhere, XX  00000"
phone: "123-456-7890"
email: "dude@place.com"
affiliation: ""
---
```

Set these headers and then hit one of the commands below. This produces a manuscript in the proper format for a publication: 

![The submission format is for submitting a story or article to a publication.](/assets/images/submission-screenshot.png)

| Command | Output |
| -------------- | --------------- |
| `Space-ps` | Submission in PDF format |
| `Space-pS` | Submission in .odt (LibreOffice) format |

Submission in .docx format (exported from LibreOffice) coming soon! 

