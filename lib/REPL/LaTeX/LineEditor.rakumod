use nqp;
use REPL::LaTeX::Completer;
use REPL::LaTeX::Plugin;
use REPL::LaTeX::RawEditor;

unit module REPL::LaTeX::LineEditor:ver<0.1.0>;

#| Build a completion callback for the `Linenoise` module:
#|   linenoiseSetCompletionCallback(linenoise-callback($completer));
our sub linenoise-callback(
    REPL::LaTeX::Completer:D $completer = REPL::LaTeX::Completer.new,
    &add-completion?
    --> Callable:D
) is export {
    -> Str $line, $lc {
        my $res = $completer.complete($line // '', ($line // '').chars);
        if $res.has-matches {
            my &adder = &add-completion // (try require ::('Linenoise') <&linenoiseAddCompletion>);
            for $res.lines -> $candidate {
                &adder($lc, $candidate) if &adder.defined;
            }
        }
    }
}

#| Build a Readline-compatible completion generator for a partial token `$text`.
our sub readline-completions(
    Str:D $text,
    REPL::LaTeX::Completer:D $completer = REPL::LaTeX::Completer.new
    --> List
) is export {
    $completer.complete($text, $text.chars).candidates.List
}

#| Run an interactive Raku REPL with Julia-like LaTeX Tab completion.
#|
#| Backend selection order:
#|   1. `REPL` (lizmat/REPL) via `:additional-completions`
#|   2. `Linenoise` via `linenoiseSetCompletionCallback`
#|   3. Built-in zero-dependency `RawEditor` (raw-mode TTY with Tab completion,
#|      multi-line input, bracketed paste, and Unicode-safe backspace)
our sub run-latex-repl(
    Str:D :$prompt                = 'raku> ',
    Str:D :$continuation-prompt   = '* ',
    :%extra-symbols               = {},
    Bool:D :$expand-unique-prefix = True,
    Str :$backend,
) is export {
    my $completer = REPL::LaTeX::Completer.new(
        :%extra-symbols,
        :$expand-unique-prefix,
    );

    # 1. Prefer lizmat/REPL when available
    if !$backend.defined || $backend eq 'REPL' {
        if (try require ::('REPL')) !=== Nil {
            return start-lizmat-repl(:%extra-symbols, :$expand-unique-prefix);
        }
        die "Requested backend 'REPL' is not installed." if $backend.defined;
    }

    # Persistent Rakudo interactive evaluator using the compiler's $*CTXSAVE hook,
    # so `class`, `sub`, and `my` declarations persist across REPL lines.
    my $compiler = nqp::getcomp('Raku') // nqp::getcomp('perl6');
    my $save-ctx;
    my class CtxSaver {
        method ctxsave() { $save-ctx := nqp::ctxcaller(nqp::ctx()) }
    }
    my $eval = sub (Str:D $code) {
        my $*CTXSAVE := CtxSaver;
        my $outer := nqp::isconcrete($save-ctx) ?? $save-ctx !! nqp::ctx();
        $compiler.eval($code, :outer_ctx($outer), :interactive(1))
    };

    # 2. Linenoise when installed
    if !$backend.defined || $backend eq 'Linenoise' {
        if (try require ::('Linenoise') <&linenoise &linenoiseHistoryAdd &linenoiseSetCompletionCallback &linenoiseAddCompletion>) !=== Nil {
            my &ln-read = ::('Linenoise::&linenoise');
            my &ln-hist = ::('Linenoise::&linenoiseHistoryAdd');
            my &ln-set  = ::('Linenoise::&linenoiseSetCompletionCallback');
            my &ln-add  = ::('Linenoise::&linenoiseAddCompletion');

            &ln-set(linenoise-callback($completer, &ln-add));
            say "Raku LaTeX REPL (Linenoise backend). Type :latex <char> for help, :q to quit.";

            my Str $pending = '';
            while (my $line = &ln-read($pending.chars ?? $continuation-prompt !! $prompt)).defined {
                if !$pending.chars {
                    last if $line.trim eq ':q' | ':quit' | 'exit';
                    next unless $line.trim.chars;

                    if $line ~~ /^ ':latex' \s+ (.+?) \s* $/ {
                        say $completer.describe(~$0);
                        next;
                    }
                }

                $pending = $pending.chars ?? "$pending\n$line" !! $line;
                next if is-incomplete($pending);

                &ln-hist($pending);
                my $code = $pending;
                $pending = '';

                try {
                    my $res = $eval($code);
                    say $res.gist unless $res === Nil;
                    CATCH { default { $*ERR.say: .message } }
                }
            }
            return;
        }
        die "Requested backend 'Linenoise' is not installed." if $backend.defined;
    }

    # 3. Built-in zero-dependency raw-mode TTY editor (full Tab completion, multi-line & shell mode)
    my $editor = REPL::LaTeX::RawEditor.new(:$completer);
    say "Raku LaTeX REPL (built-in RawEditor). Press <TAB> after \\alpha, \\^2, \\guillemotright, etc.";
    say "Tip: Press `;` on empty line for shell> mode (Backspace x2 to return). `:latex <char>` for help, `:q` or Ctrl-D to quit.";

    my sub run-shell-command(Str:D $cmd) {
        my $trimmed = $cmd.trim;
        return unless $trimmed.chars;

        # Built-in `cd` so directory changes persist inside the REPL process
        if $trimmed eq 'cd' || $trimmed ~~ /^ 'cd' \s+ (.+) $/ {
            my $target = $0 ?? (~$0).trim !! ($*HOME // '.').Str;
            $target = $target.subst(/^ '~' /, ($*HOME // '~').Str);
            if chdir($target) {
                say $*CWD;
            }
            else {
                $*ERR.say: "cd: failed to change directory to '$target'";
            }
            return;
        }

        my $proc = shell $trimmed;
        if $proc.exitcode != 0 {
            $*ERR.say: "(shell exited with status {$proc.exitcode})";
        }
    }

    my Str $pending = '';
    while (my $line = $editor.readline(
        $pending.chars ?? $continuation-prompt !! $prompt,
        :$continuation-prompt,
        allow-shell-switch => !$pending.chars,
        :!record-history,
    )).defined {
        if $editor.interrupted {
            $pending = '';
            next;
        }

        if $editor.mode eq 'shell' {
            $editor.add-history($line);
            run-shell-command($line);
            next;
        }

        if !$pending.chars {
            last if $line.trim eq ':q' | ':quit' | 'exit';
            next unless $line.trim.chars;

            if $line ~~ /^ ':latex' \s+ (.+?) \s* $/ {
                $editor.add-history($line);
                say $completer.describe(~$0);
                next;
            }
        }

        $pending = $pending.chars ?? "$pending\n$line" !! $line;
        next if is-incomplete($pending);

        my $code = $pending;
        $pending = '';
        $editor.add-history($code);

        try {
            my $res = $eval($code);
            say $res.gist unless $res === Nil;
            CATCH { default { $*ERR.say: .message } }
        }
    }
}
