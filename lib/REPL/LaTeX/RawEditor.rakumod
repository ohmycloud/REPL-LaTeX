use REPL::LaTeX::Completer;

unit class REPL::LaTeX::RawEditor:ver<0.1.0>;

has REPL::LaTeX::Completer:D $.completer = REPL::LaTeX::Completer.new;
has Str @.history;

#| Current editing buffer, cursor position (in graphemes), and REPL mode ('raku' | 'shell').
has Str:D  $.buffer           = '';
has Int:D  $.pos              = 0;
has Str:D  $.mode             = 'raku';
has Bool:D $.interrupted      = False;
has Int:D  $!empty-backspaces = 0;
has Int    $!hist-idx;
has Str    $!saved-line       = '';
has Bool:D $!in-paste         = False;
has Int:D  $!drawn-lines      = 1;
has Int:D  $!cursor-row       = 0;

#| Approximate terminal display width (ignores ANSI escapes; 2 for wide CJK/emoji, 0 for combining).
our sub display-width(Str:D $s --> Int:D) is export {
    my $plain = $s.subst(/\e '[' <[ 0..9 ; ]>* <[ A..Z a..z ]>/, '', :g);
    my Int $w = 0;
    for $plain.comb -> $g {
        if $g ~~ /^ <:Mn + :Me> $/ {
            # Combining mark: 0 columns
        }
        elsif $g ~~ /^ <:East_Asian_Width<W> + :East_Asian_Width<F>> $/ {
            $w += 2;
        }
        else {
            $w += 1;
        }
    }
    $w
}

#| Classify whether a RakuAST parse exception indicates incomplete input (EOF before closing).
sub is-incomplete-exception(Exception:D $ex --> Bool:D) {
    return True if $ex ~~ X::Comp::FailGoal;
    return True if $ex ~~ X::Syntax::Missing;

    if $ex ~~ X::Comp::Group {
        for |$ex.sorrows, |($ex.panic ?? ($ex.panic,) !! ()) -> $sub {
            return True if is-incomplete-exception($sub);
        }
    }

    my $msg = $ex.message // '';
    return True if $msg ~~ /
        'Ending delimiter ' .* ' not found'
        | 'Missing required term after infix'
        | 'couldn\'t find final'
        | 'Regex not terminated'
        | 'Unexpected end of'
        | 'Missing block'
    /;

    False
}

#| Check whether a Raku code buffer is syntactically incomplete using RakuAST (`Str.AST`).
#|
#| Parses inside a throwaway lexical module (`my module __REPL_AST_CHECK_N { ... }`)
#| so partial `class`/`role`/`sub` declarations never pollute `GLOBAL`.
our sub is-incomplete(Str:D $code --> Bool:D) is export {
    return False unless $code.trim.chars;
    return False if $code ~~ /^ \s* 'unit' \s+ /;

    state Int $seq = 0;
    my $pkg     = '__REPL_AST_CHECK_' ~ ++$seq;
    my $wrapped = "my module $pkg \{\n$code\n\}";

    try $wrapped.AST;
    return False unless $!;

    is-incomplete-exception($!)
}

#| Reset editing buffer for a new line (preserves current mode: 'raku' or 'shell').
method reset-line(--> Nil) {
    $!buffer           = '';
    $!pos              = 0;
    $!interrupted      = False;
    $!empty-backspaces = 0;
    $!hist-idx         = Nil;
    $!saved-line       = '';
    $!drawn-lines      = 1;
    $!cursor-row       = 0;
}

#| Insert text at the current cursor position.
method insert(Str:D $text --> Nil) {
    $!empty-backspaces = 0;
    $!buffer = $!buffer.substr(0, $!pos) ~ $text ~ $!buffer.substr($!pos);
    $!pos   += $text.chars;
}

#| Handle ';' key: on an empty line in 'raku' mode, switch to 'shell' mode.
#| Returns True if mode switched, False if ';' was inserted normally.
method handle-semicolon(Bool:D :$allow-shell-switch = True --> Bool:D) {
    if $allow-shell-switch && !$!in-paste && $!mode eq 'raku' && $!buffer eq '' && $!pos == 0 {
        $!mode             = 'shell';
        $!empty-backspaces = 0;
        return True;
    }
    self.insert(';');
    False
}

#| Delete one grapheme before the cursor (handles Unicode like ², «, » cleanly).
#| In 'shell' mode on an empty line, pressing Backspace twice returns to 'raku' mode.
method backspace(--> Bool:D) {
    if $!pos > 0 {
        $!empty-backspaces = 0;
        $!buffer = $!buffer.substr(0, $!pos - 1) ~ $!buffer.substr($!pos);
        $!pos--;
        return True;
    }

    if $!mode eq 'shell' && $!buffer eq '' {
        $!empty-backspaces++;
        if $!empty-backspaces >= 2 {
            $!mode             = 'raku';
            $!empty-backspaces = 0;
            return True;
        }
    }

    False
}

#| Delete one grapheme at the cursor.
method delete-forward(--> Bool:D) {
    $!empty-backspaces = 0;
    return False if $!pos >= $!buffer.chars;
    $!buffer = $!buffer.substr(0, $!pos) ~ $!buffer.substr($!pos + 1);
    True
}

#| Handle Tab key: expand LaTeX abbreviation at cursor.
#| Returns a List of ambiguous candidates to display (empty if resolved or no match).
method handle-tab(--> List) {
    $!empty-backspaces = 0;
    my $res = $!completer.complete($!buffer, $!pos);
    return () unless $res.has-matches;

    # Single match (exact LaTeX symbol or unique prefix)
    if $res.candidates.elems == 1 {
        my $rep  = $res.candidates[0];
        my $head = $!buffer.substr(0, $res.start);
        my $tail = $!buffer.substr($res.end);
        $!buffer = $head ~ $rep ~ $tail;
        $!pos    = $res.start + $rep.chars;
        return ();
    }

    # Multiple matches: extend to longest common prefix if possible
    my $lcp = $res.common-prefix;
    if $lcp.chars > $res.token.chars {
        my $head = $!buffer.substr(0, $res.start);
        my $tail = $!buffer.substr($res.end);
        $!buffer = $head ~ $lcp ~ $tail;
        $!pos    = $res.start + $lcp.chars;
        return ();
    }

    # Ambiguous: return candidates so the UI can display them below the prompt
    $res.candidates.List
}

#| Navigate history backwards (Up arrow).
method history-prev(--> Nil) {
    $!empty-backspaces = 0;
    return unless @!history;
    if !$!hist-idx.defined {
        $!saved-line = $!buffer;
        $!hist-idx   = @!history.elems - 1;
    }
    elsif $!hist-idx > 0 {
        $!hist-idx--;
    }
    $!buffer = @!history[$!hist-idx];
    $!pos    = $!buffer.chars;
}

#| Navigate history forwards (Down arrow).
method history-next(--> Nil) {
    $!empty-backspaces = 0;
    return unless $!hist-idx.defined;
    if $!hist-idx < @!history.elems - 1 {
        $!hist-idx++;
        $!buffer = @!history[$!hist-idx];
    }
    else {
        $!hist-idx = Nil;
        $!buffer   = $!saved-line;
    }
    $!pos = $!buffer.chars;
}

#| Record a non-empty entry (single-line or multi-line) in history.
method add-history(Str:D $line --> Nil) {
    return unless $line.trim.chars;
    return if @!history && @!history[*-1] eq $line;
    @!history.push($line);
}

#| Compute active prompt based on current mode.
method !active-prompt(Str:D $raku-prompt, Str:D $shell-prompt --> Str:D) {
    $!mode eq 'shell' ?? $shell-prompt !! $raku-prompt
}

#| Compute 0-based (row, col-in-chars) of `$!pos` inside multi-line `$!buffer`.
method !cursor-coords(--> List) {
    my $before = $!buffer.substr(0, $!pos);
    my @parts  = $before.split("\n");
    my Int $row = @parts.elems - 1;
    my Int $col = @parts[*-1].chars;
    ($row, $col)
}

#| Move cursor directly without erasing or redrawing text (eliminates flicker on Left/Right/Home/End).
method !move-cursor(Str:D $prompt, Str:D $cont-prompt = '* ' --> Nil) {
    my @lines = $!buffer.split("\n");
    my ($target-row, $char-col) = self!cursor-coords;
    my $row-prompt = $target-row == 0 ?? $prompt !! $cont-prompt;
    my $row-text   = @lines[$target-row] // '';
    my $term-col   = display-width($row-prompt) + display-width($row-text.substr(0, $char-col)) + 1;

    my $out = '';
    if $target-row < $!cursor-row {
        $out ~= "\e[{$!cursor-row - $target-row}A";
    }
    elsif $target-row > $!cursor-row {
        $out ~= "\e[{$target-row - $!cursor-row}B";
    }
    $out ~= "\e[{$term-col}G";

    print $out;
    $*OUT.flush;
    $!cursor-row = $target-row;
}

#| Atomically redraw the editing block with cursor hidden (no flicker or ghost cursors).
method !redraw(Str:D $prompt, Str:D $cont-prompt = '* ' --> Nil) {
    my $out = "\e[?25l"; # Hide cursor during atomic redraw
    $out ~= "\e[{$!cursor-row}A" if $!cursor-row > 0;
    $out ~= "\r";

    my @lines = $!buffer.split("\n");
    for @lines.kv -> $idx, $text {
        $out ~= "\r\n" if $idx > 0;
        $out ~= ($idx == 0 ?? $prompt !! $cont-prompt) ~ $text ~ "\e[K";
    }
    # Clear any leftover lines below if the new block has fewer lines than the previous one
    $out ~= "\e[J" if @lines.elems < $!drawn-lines;

    my ($target-row, $char-col) = self!cursor-coords;
    my $last-row = @lines.elems - 1;
    my $up = $last-row - $target-row;
    $out ~= "\e[{$up}A" if $up > 0;

    my $row-prompt = $target-row == 0 ?? $prompt !! $cont-prompt;
    my $row-text   = @lines[$target-row] // '';
    my $term-col   = display-width($row-prompt) + display-width($row-text.substr(0, $char-col)) + 1;
    $out ~= "\e[{$term-col}G\e[?25h"; # Restore cursor at final position

    print $out;
    $*OUT.flush;

    $!drawn-lines = @lines.elems;
    $!cursor-row  = $target-row;
}

#| Move cursor to the bottom line of the rendered block before finishing the line.
method !move-to-bottom(--> Nil) {
    my $down = ($!drawn-lines - 1) - $!cursor-row;
    print "\e[{$down}B" if $down > 0;
}

#| Read one UTF-8 character (or single raw byte for control keys) from `$in`.
method !read-char(IO::Handle:D $in --> Str) {
    my $b0-buf = $in.read(1);
    return Nil unless $b0-buf && $b0-buf.elems == 1;

    my uint8 $b0 = $b0-buf[0];
    return $b0.chr if $b0 < 0x80;

    my Int $extra = $b0 +& 0xE0 == 0xC0 ?? 1
                 !! $b0 +& 0xF0 == 0xE0 ?? 2
                 !! $b0 +& 0xF8 == 0xF0 ?? 3
                 !! 0;

    my $rest = $extra ?? $in.read($extra) !! Buf.new;
    my $full = Buf.new($b0, |$rest.list);
    $full.decode('utf-8')
}

#| Read a single line (or full multi-line bracketed paste) interactively in terminal raw mode.
#| Returns `Str` (type object) on EOF (Ctrl-D on empty line).
method readline(
    Str:D  $prompt               = 'raku> ',
    Str:D  :$shell-prompt        = "\e[31mshell> \e[0m",
    Str:D  :$continuation-prompt = '* ',
    Bool:D :$allow-shell-switch  = True,
    Bool:D :$record-history      = True,
    --> Str
) {
    self.reset-line;

    # Non-TTY fallback (e.g. piped input)
    unless $*IN.t {
        print self!active-prompt($prompt, $shell-prompt);
        $*OUT.flush;
        return $*IN.get;
    }

    my $saved = run('stty', '-g', :out).out.slurp.trim;
    run('stty', 'raw', '-echo');
    # Enable bracketed paste so multi-line pastes arrive as one atomic unit
    print "\e[?2004h";
    $*OUT.flush;
    LEAVE {
        print "\e[?2004l\e[?25h";
        $*OUT.flush;
        run('stty', $saved) if $saved;
    }

    self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);

    loop {
        my $ch = self!read-char($*IN);
        return Str unless $ch.defined;

        my $ord = $ch.ord;

        # Enter (\r or \n)
        if $ord == 0x0D || $ord == 0x0A {
            # Inside a bracketed paste: buffer newline instead of evaluating prematurely!
            if $!in-paste {
                self.insert("\n");
                $!drawn-lines++;
                $!cursor-row++;
                print "\r\n" ~ $continuation-prompt;
                $*OUT.flush;
                next;
            }
            self!move-to-bottom;
            print "\r\n";
            $*OUT.flush;
            my $result = $!buffer;
            self.add-history($result) if $record-history;
            return $result;
        }

        # Tab (\t): literal indent during bracketed paste, otherwise LaTeX completion
        if $ord == 0x09 {
            if $!in-paste {
                self.insert('    ');
                print '    ';
                $*OUT.flush;
                next;
            }
            my @cands = self.handle-tab;
            if @cands {
                self!move-to-bottom;
                print "\r\n" ~ @cands.join('  ') ~ "\r\n";
                $!drawn-lines = 1;
                $!cursor-row  = 0;
            }
            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }

        # Backspace (DEL 0x7F or BS 0x08)
        if $ord == 0x7F || $ord == 0x08 {
            self.backspace;
            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }

        # Ctrl-C: cancel current line (and signal caller to clear any multi-line buffer)
        if $ord == 0x03 {
            self!move-to-bottom;
            print "^C\r\n";
            $*OUT.flush;
            self.reset-line;
            $!interrupted = True;
            return '';
        }

        # Ctrl-D: EOF on empty line, otherwise delete forward
        if $ord == 0x04 {
            if $!buffer eq '' {
                print "\r\n";
                $*OUT.flush;
                return Str;
            }
            self.delete-forward;
            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }

        # Ctrl-A / Ctrl-E / Ctrl-K / Ctrl-U
        if $ord == 0x01 {
            $!empty-backspaces = 0;
            my $last-nl = $!buffer.substr(0, $!pos).rindex("\n");
            $!pos = $last-nl.defined ?? $last-nl + 1 !! 0;
            self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }
        if $ord == 0x05 {
            $!empty-backspaces = 0;
            my $next-nl = $!buffer.index("\n", $!pos);
            $!pos = $next-nl.defined ?? $next-nl !! $!buffer.chars;
            self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }
        if $ord == 0x0B {
            $!empty-backspaces = 0;
            my $next-nl = $!buffer.index("\n", $!pos);
            $!buffer = $next-nl.defined
                ?? $!buffer.substr(0, $!pos) ~ $!buffer.substr($next-nl)
                !! $!buffer.substr(0, $!pos);
            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }
        if $ord == 0x15 {
            $!empty-backspaces = 0;
            my $last-nl = $!buffer.substr(0, $!pos).rindex("\n");
            my $start   = $last-nl.defined ?? $last-nl + 1 !! 0;
            $!buffer = $!buffer.substr(0, $start) ~ $!buffer.substr($!pos);
            $!pos    = $start;
            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            next;
        }

        # ANSI Escape sequences (Arrows, Home, End, Delete, Bracketed Paste 200~ / 201~)
        if $ord == 0x1B {
            my $b1 = self!read-char($*IN);
            if $b1.defined && $b1 eq '[' {
                my $b2 = self!read-char($*IN);
                given $b2 {
                    when 'A' {
                        self.history-prev;
                        self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when 'B' {
                        self.history-next;
                        self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when 'C' {
                        $!empty-backspaces = 0;
                        $!pos++ if $!pos < $!buffer.chars;
                        self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when 'D' {
                        $!empty-backspaces = 0;
                        $!pos-- if $!pos > 0;
                        self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when 'H' {
                        $!empty-backspaces = 0;
                        $!pos = 0;
                        self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when 'F' {
                        $!empty-backspaces = 0;
                        $!pos = $!buffer.chars;
                        self!move-cursor(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                    }
                    when '2' | '3' {
                        # Read CSI numeric sequence ending in '~' (e.g. 3~, 200~, 201~)
                        my $seq = $b2;
                        while (my $bn = self!read-char($*IN)).defined {
                            $seq ~= $bn;
                            last if $bn eq '~' || $bn ~~ /^ <[ A..Z a..z ]> $/;
                        }
                        if $seq eq '3~' {
                            self.delete-forward;
                            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                        }
                        elsif $seq eq '200~' {
                            $!in-paste = True;
                        }
                        elsif $seq eq '201~' {
                            $!in-paste = False;
                            # If pasted block ended with newline and is syntactically complete, submit immediately
                            if $!buffer.ends-with("\n") {
                                my $result = $!buffer.chomp;
                                if $!mode eq 'shell' || !is-incomplete($result) {
                                    print "\r\e[K";
                                    $*OUT.flush;
                                    self.add-history($result) if $record-history;
                                    return $result;
                                }
                            }
                            self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
                        }
                    }
                }
            }
            next;
        }

        # ';' on empty line in 'raku' mode switches immediately to 'shell' mode
        if $ch eq ';' {
            self.handle-semicolon(:$allow-shell-switch);
            if $!in-paste {
                print ';';
                $*OUT.flush;
            }
            else {
                self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            }
            next;
        }

        # Printable characters (ASCII >= 0x20 or any Unicode char)
        if $ord >= 0x20 {
            self.insert($ch);
            if $!in-paste {
                print $ch;
                $*OUT.flush;
            }
            else {
                self!redraw(self!active-prompt($prompt, $shell-prompt), $continuation-prompt);
            }
        }
    }
}
