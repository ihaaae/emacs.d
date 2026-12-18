# Working on this Emacs configuration

**Read [Architecture in README.org](README.org#L42-L109) before changing behavior.** Check *Interaction model* and the relevant entry under *Fundamental operations* for what users expect. See [How the configuration is organized](README.org#L110-L164) for startup order, the module index, and personal overrides.

Configuration modules live in `lisp/`. The repository ships the libraries in `site-lisp/`. For installed packages, look up the named symbols with `M-x find-function` or search `elpa/` for the indicated source file.

## 1. Evil states

### Major modes and Evil states

A buffer can change Evil state without changing major mode. Emacs state is itself an Evil state.

- Evil defines `evil-define-state` in `evil-core.el`. Compare the `normal`, `insert`, and `emacs` definitions in `evil-states.el`.
- [init-evil.el · my-initial-evil-state-per-major-mode](lisp/init-evil.el#L195-L229) sets Dired to `emacs` and Grep to `normal`.

### Initial state and state transitions

For a buffer’s initial state, check [my-initial-evil-state-per-buffer-name](lisp/init-evil.el#L232-L234) before the major-mode table. [init-evil.el registers both](lisp/init-evil.el#L431-L436); `evil-initial-state` in `evil-core.el` resolves them. For later transitions, inspect the command that changes state.

### Input methods and state-dependent behavior

Evil can restore a buffer’s input method on re-entering Insert. Check `current-input-method` after the state change before toggling it. Keep the global `evil-escape-mode` enabled so English buffers still recognize `kj`.

| Behavior | Source |
| --- | --- |
| Enter Insert or toggle Rimel | [init-chinese.el · my-toggle-input-method](lisp/init-chinese.el) also configures comma handling and terminal ESC for Rimel. |
| Suspend `kj` in the current buffer | [init-evil.el · evil-escape-inhibit-functions](lisp/init-evil.el#L164-L169) checks the buffer’s input method. |
| Report state without changing it | [init-chinese.el · my-report-input-method](lisp/init-chinese.el) reports the input method. [init-evil.el · my-show-evil-state](lisp/init-evil.el#L334-L353) updates the mode line. |

## 2. Keymaps, key bindings, and commands

### Binding scope: state, mode, and buffer

Check `C-h k` in the affected buffer and state. Two functions on `ffip-diff-mode-hook` illustrate different scopes:

- [init-evil.el · my-ffip-diff-mode-hook-setup](lisp/init-evil.el#L52-L60) binds `RET` locally in Normal state with `evil-local-set-key`.
- [init-hydra.el · ffip-diff-mode-hook-hydra-setup](lisp/init-hydra.el#L88-L111) overrides the global `C-c C-y` menu in the mode’s local keymap with `local-set-key`.

### Leader keys and General definers

[general-create-definer](site-lisp/general/general.el#L1345-L1358) groups shared binding options.

- Change shared prefixes and Evil states in [init-evil.el](lisp/init-evil.el#L308-L320). Change the commands bound under those prefixes in [init-leader.el](lisp/init-leader.el).
- For a mode-specific prefix, see [my-javascript-leader-def](lisp/init-evil.el#L469-L480), which specifies `js2-mode-map`.
- Search `lisp/` for calls to the definer before assigning a key. [init-ediff.el](lisp/init-ediff.el#L52-L63) also uses `my-space-leader-def`; the filename does not restrict those bindings to Ediff.

### Commands and their entry points

[init-leader.el · `, r r`](lisp/init-leader.el#L101) and [init-hydra.el · launcher `f`](lisp/init-hydra.el#L36-L44) both invoke [init-misc.el · my-recentf](lisp/init-misc.el#L1277-L1308). Change the command to change file selection across all entry points.

For `, s h`, [init-essential.el](lisp/init-essential.el#L39-L58) stores and selects search strings. [init-evil.el](lisp/init-evil.el#L325-L327) determines which searches add entries.

### Prefix hints and transient keymaps

[Which-Key](lisp/init-misc.el#L810-L823) displays existing bindings. `defhydra` in `hydra.el` generates an entry command (*body*) and temporary bindings (*heads*).

[init-leader.el · `SPC g`](lisp/init-leader.el#L190) invokes `my-hydra-git/body`. Compare the exit policies in `init-hydra.el`: [my-hydra-git](lisp/init-hydra.el#L464-L508) exits by default; [my-hydra-window](lisp/init-hydra.el#L418-L460) keeps movement keys active.

## 3. Motions, text objects, ranges, and operators

### Ranges separate what to edit from how to edit it

```text
Motion (point and destination) ─┐                ┌─> Operator acts on the range
                                ├─> Evil range ──┤
Text object (both bounds) ──────┘                └─> Visual selection changes
```

`evil-range` in `evil-common.el` constructs `(BEG END [TYPE] PROPERTIES...)`. See `evil-macros.el` for the contracts of `evil-define-motion`, `evil-define-text-object`, and `evil-define-operator`.

### Inner and outer text objects

[init-evil.el · my-evil-define-and-bind-text-object](lisp/init-evil.el#L64-L85) registers paired definitions in `evil-inner-text-objects-map` and `evil-outer-text-objects-map`. Reuse it when two delimiter patterns suffice.

### How the configuration finds boundaries

Change path and statement boundaries in [init-text-object.el](lisp/init-text-object.el). Change bracket matching and text object bindings in [init-evil.el](lisp/init-evil.el).

| Object | Boundary calculation | Definitions and bindings in `init-evil.el` |
| --- | --- | --- |
| Brackets | [my-evil-paren-range](lisp/init-evil.el#L124-L147) chooses the shortest enclosing match across four bracket pairs. | [ig / ag](lisp/init-evil.el#L149-L160) control delimiter inclusion separately from `:extend-selection`. |
| Paths | [my-evil-path-extract-region](lisp/init-text-object.el#L120-L169) finds both filename and path bounds. | [if / af](lisp/init-evil.el#L94-L121) return the filename or full path as an `evil-range`. |
| Statements | [my-statement-bounds](lisp/init-text-object.el#L171-L182) skips indentation and optionally excludes the assignment prefix and final semicolon. | [iv / av](lisp/init-evil.el#L273-L282) select the inner or full statement. |

### Operator-Pending, Visual selections, and the active region

In `yig`, the pending yank operator takes its range directly from `ig`. In `vig`, the same object changes the Visual selection. Outside Evil, [fastctags-read-keyword](site-lisp/fastctags/fastctags.el#L1644-L1665) reads the active region as the search term, regardless of which object selected it.

## 4. Completion tables, candidates, categories, and actions

### Candidate sources and completion tables

[init-misc.el · my-recentf](lisp/init-misc.el#L1277-L1308) passes a filename list to `completing-read`. [fastctags.el · fastctags-grep](site-lisp/fastctags/fastctags.el#L1744-L1804) wraps existing matches in a completion table. Filtering those candidates never reruns grep.

To change the original query, see [init-essential.el · my-grep-pinyin-in-project](lisp/init-essential.el#L23-L37), which temporarily binds `fastctags-convert-grep-keyword`.

### Matching, presentation, and annotations

| Responsibility | Configuration in `init-completing-read.el` |
| --- | --- |
| Match candidates and override the `file` category | [Orderless · completion-styles and completion-category-overrides](lisp/init-completing-read.el#L34-L39) |
| Display, navigate, and annotate candidates | [Vertico · vertico-map](lisp/init-completing-read.el#L7-L29) and [Marginalia](lisp/init-completing-read.el#L51-L56) |
| Provide line and outline commands | [Consult · consult-line and consult-outline](lisp/init-completing-read.el#L41-L49) |

### Categories, targets, and actions

[fastctags-grep-completion-table](site-lisp/fastctags/fastctags.el#L1734-L1742) returns `(category . fastctags-grep)` in its metadata. Embark normally uses the category as the target type for `embark-act`. The table’s `action` argument belongs to the completion protocol; it is separate from an Embark action.

### Exporting a candidate set

```text
fastctags-grep completion table
├─ RET: one match ──────────────> fastctags-open-file-api ──────> Source buffer
└─ embark-export: filtered set
   └─ category: fastctags-grep ─> embark-consult-export-grep ──> Grep buffer
```

[init-completing-read.el · embark-exporters-alist](lisp/init-completing-read.el#L58-L69) connects the category to the exporter. If the result format changes, check both [fastctags-open-file-api](site-lisp/fastctags/fastctags.el#L1347-L1362) and `embark-consult-export-grep` in `embark-consult.el`.

**Finishing a Wgrep edit saves the affected files** ([init-misc.el · wgrep-auto-save-buffer](lisp/init-misc.el#L779-L784)). Export alone leaves them untouched.

### Minibuffer completion and completion at point

[init-company.el](lisp/init-company.el#L70-L76) calls [fastctags-auto-setup](site-lisp/fastctags/fastctags.el#L1830-L1836) to register a buffer-local completion function in programming modes. [fastctags-completion-at-point](site-lisp/fastctags/fastctags.el#L769-L790) supplies replacement bounds and a completion table for symbols with its own category, `fastctags-complete`.
