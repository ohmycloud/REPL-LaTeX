use REPL::LaTeX::Completer;

unit module REPL::LaTeX::Plugin:ver<0.1.0>;

my REPL::LaTeX::Completer $DEFAULT-COMPLETER .= new;

#| Default completion callback compatible with lizmat/REPL's `:additional-completions`.
#|
#| Usage with lizmat/REPL:
#|   use REPL;
#|   use REPL::LaTeX::Plugin;
#|   REPL.new(:additional-completions(&latex-completion)).repl;
our sub latex-completion(Str:D $line, Int:D $pos --> List) is export {
    $DEFAULT-COMPLETER.complete-lines($line, $pos)
}

#| Create a customized completion callback closure for lizmat/REPL.
our sub make-latex-completer(
    :%extra-symbols               = {},
    Bool:D :$expand-unique-prefix = True,
    Int:D  :$min-prefix-chars     = 2,
    --> Callable:D
) is export {
    my $completer = REPL::LaTeX::Completer.new(
        :%extra-symbols,
        :$expand-unique-prefix,
        :$min-prefix-chars,
    );
    -> Str:D $line, Int:D $pos { $completer.complete-lines($line, $pos) }
}

#| Launch lizmat/REPL with LaTeX Tab completion enabled.
#| Requires the `REPL` distribution (`zef install REPL`) to be installed.
our sub start-lizmat-repl(
    :%extra-symbols               = {},
    Bool:D :$expand-unique-prefix = True,
    *@extra-completions,
    *%repl-args,
) is export {
    my $repl-class = try require ::('REPL');
    if $repl-class === Nil {
        die "The 'REPL' module is not installed. Run `zef install REPL` first.";
    }

    my &latex = make-latex-completer(:%extra-symbols, :$expand-unique-prefix);
    my @completions = &latex, |@extra-completions;

    $repl-class.new(
        :additional-completions(@completions),
        |%repl-args,
    ).repl;
}
