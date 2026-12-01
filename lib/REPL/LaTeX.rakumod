use REPL::LaTeX::Symbols;
use REPL::LaTeX::Emoji;
use REPL::LaTeX::Completer;
use REPL::LaTeX::Plugin;
use REPL::LaTeX::LineEditor;

module REPL::LaTeX:ver<0.1.1> { }

#| Re-export core symbols, completer helpers, lizmat/REPL plugin, and REPL runner.
sub EXPORT {
    Map.new:
        '%LATEX-SYMBOLS'        => %LATEX-SYMBOLS,
        '%EMOJI-SYMBOLS'        => %EMOJI-SYMBOLS,
        '%SUPERSCRIPTS'         => %SUPERSCRIPTS,
        '%SUBSCRIPTS'           => %SUBSCRIPTS,
        '&convert-script'       => &convert-script,
        '&lookup-latex-symbol'  => &lookup-latex-symbol,
        '&prefix-matches'       => &prefix-matches,
        '&reverse-lookup'       => &reverse-lookup,
        '&latex-completion'     => &latex-completion,
        '&make-latex-completer' => &make-latex-completer,
        '&start-lizmat-repl'    => &start-lizmat-repl,
        '&linenoise-callback'   => &linenoise-callback,
        '&readline-completions' => &readline-completions,
        '&run-latex-repl'       => &run-latex-repl,
}
