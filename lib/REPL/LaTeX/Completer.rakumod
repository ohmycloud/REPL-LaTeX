use REPL::LaTeX::Symbols;

unit class REPL::LaTeX::Completer:ver<0.1.0>;

#| Structured completion result for a given line and cursor position.
class Result is export {
    has Int:D $.start      is required;  #= Start char index of the \... token
    has Int:D $.end        is required;  #= Cursor position (exclusive end)
    has Str:D $.token      is required;  #= Raw matched token, e.g. '\alpha' or '\guillemot'
    has Bool:D $.exact     = False;      #= True when the token resolved directly to Unicode
    has @.candidates;                    #= Candidate replacement strings (Unicode or \name)
    has @.lines;                         #= Full line replacements ready for REPL frontends

    method has-matches(--> Bool:D) { ?@!candidates }

    #| Longest common prefix among candidates (useful for partial Tab expansion).
    method common-prefix(--> Str:D) {
        return '' unless @!candidates;
        my $prefix = @!candidates[0];
        for @!candidates[1..*] -> $cand {
            my $max = min($prefix.chars, $cand.chars);
            my $i = 0;
            $i++ while $i < $max && $prefix.substr($i, 1) eq $cand.substr($i, 1);
            $prefix = $prefix.substr(0, $i);
            last unless $prefix.chars;
        }
        $prefix
    }
}

#| Optional user-defined LaTeX => Unicode mappings.
has %.extra-symbols;

#| When True, a unique prefix (e.g. \guillemotl) expands directly to its Unicode symbol («).
#| When False, it expands to the full LaTeX abbreviation (\guillemotleft) first.
has Bool:D $.expand-unique-prefix = True;

#| Minimum length after '\' before prefix search triggers (avoids noisy single-char matches).
has Int:D $.min-prefix-chars = 2;

#| Register a custom LaTeX abbreviation at runtime.
method register(Str:D $latex, Str:D $unicode --> Nil) {
    my $key = $latex.starts-with('\\') ?? $latex !! '\\' ~ $latex;
    %!extra-symbols{$key} = $unicode;
}

#| Extract the trailing LaTeX-like token immediately before cursor `$pos`.
#| Returns a Pair ($start-index => $token) or Nil if none.
method extract-token(Str:D $line, Int:D $pos = $line.chars --> Pair) {
    my $clamped = 0 max ($pos min $line.chars);
    my $before  = $line.substr(0, $clamped);

    # Avoid colliding with Raku's built-in \c[...] Unicode name escape
    return Nil if $before ~~ / '\\c[' <-[\]]>* $ /;

    # Match:
    #   1) Superscript / subscript sequences: \^2, \^123, \^n+1, \_2, \_i
    #   2) Fraction shorthands: \1/2, \3/4
    #   3) Standard LaTeX commands: \alpha, \guillemotleft, \bbR
    if $before ~~ / ( '\\' [ <[ ^ _ ]> <[ A..Z a..z 0..9 + \- = ( ) ]>+
                           | <[ 0..9 ]>+ '/' <[ 0..9 ]>+
                           | <[ A..Z a..z ]>+ ] ) $ / {
        my $token = ~$0;
        my $start = $clamped - $token.chars;
        return $start => $token;
    }

    Nil
}

#| Compute completions for `$line` at cursor position `$pos`.
method complete(Str:D $line, Int:D $pos = $line.chars --> Result) {
    my $clamped = 0 max ($pos min $line.chars);
    my $found   = self.extract-token($line, $clamped);
    return Result.new(start => $clamped, end => $clamped, token => '') unless $found;

    my ($start, $token) = $found.kv;
    my $head = $line.substr(0, $start);
    my $tail = $line.substr($clamped);

    # 1. Exact match (including \^... and \_...)
    with lookup-latex-symbol($token, extra => %!extra-symbols) -> $unicode {
        return Result.new(
            :$start,
            end        => $clamped,
            :$token,
            exact      => True,
            candidates => ($unicode,),
            lines      => ($head ~ $unicode ~ $tail,),
        );
    }

    # 2. Prefix match (skip if shorter than min-prefix-chars after '\')
    return Result.new(:$start, end => $clamped, :$token)
        if $token.chars - 1 < $!min-prefix-chars;

    my @matches = prefix-matches($token, extra => %!extra-symbols);
    return Result.new(:$start, end => $clamped, :$token) unless @matches;

    # Unique prefix match
    if @matches.elems == 1 {
        my $replacement = $!expand-unique-prefix
            ?? @matches[0].value
            !! @matches[0].key;
        return Result.new(
            :$start,
            end        => $clamped,
            :$token,
            exact      => $!expand-unique-prefix,
            candidates => ($replacement,),
            lines      => ($head ~ $replacement ~ $tail,),
        );
    }

    # Multiple prefix matches: return candidate LaTeX commands (and their full lines)
    my @cands = @matches.map(*.key);
    my @lines = @cands.map({ $head ~ $_ ~ $tail });
    Result.new(
        :$start,
        end        => $clamped,
        :$token,
        exact      => False,
        candidates => @cands,
        lines      => @lines,
    )
}

#| Convenience helper matching lizmat/REPL's :additional-completions signature.
method complete-lines(Str:D $line, Int:D $pos = $line.chars --> List) {
    self.complete($line, $pos).lines.List
}

#| Describe how to type a Unicode character/string in the REPL.
method describe(Str:D $unicode --> Str:D) {
    my @seqs = reverse-lookup($unicode, extra => %!extra-symbols);
    return qq{"$unicode" has no registered LaTeX abbreviation.} unless @seqs;

    my $names = $unicode.comb.map(*.uniname).join(', ');
    my $hints = @seqs.map({ "$_ <TAB>" }).join(', ');
    qq{"$unicode" ($names) can be typed by: $hints}
}
