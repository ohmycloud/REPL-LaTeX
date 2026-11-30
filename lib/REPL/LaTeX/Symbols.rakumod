unit module REPL::LaTeX::Symbols:ver<0.1.0>;

our %SUPERSCRIPTS is export = (
    '0' => '⁰', '1' => '¹', '2' => '²', '3' => '³', '4' => '⁴',
    '5' => '⁵', '6' => '⁶', '7' => '⁷', '8' => '⁸', '9' => '⁹',
    '+' => '⁺', '-' => '⁻', '=' => '⁼', '(' => '⁽', ')' => '⁾',
    'a' => 'ᵃ', 'b' => 'ᵇ', 'c' => 'ᶜ', 'd' => 'ᵈ', 'e' => 'ᵉ',
    'f' => 'ᶠ', 'g' => 'ᵍ', 'h' => 'ʰ', 'i' => 'ⁱ', 'j' => 'ʲ',
    'k' => 'ᵏ', 'l' => 'ˡ', 'm' => 'ᵐ', 'n' => 'ⁿ', 'o' => 'ᵒ',
    'p' => 'ᵖ', 'r' => 'ʳ', 's' => 'ˢ', 't' => 'ᵗ', 'u' => 'ᵘ',
    'v' => 'ᵛ', 'w' => 'ʷ', 'x' => 'ˣ', 'y' => 'ʸ', 'z' => 'ᶻ',
    'A' => 'ᴬ', 'B' => 'ᴮ', 'D' => 'ᴰ', 'E' => 'ᴱ', 'G' => 'ᴳ',
    'H' => 'ᴴ', 'I' => 'ᴵ', 'J' => 'ᴶ', 'K' => 'ᴷ', 'L' => 'ᴸ',
    'M' => 'ᴹ', 'N' => 'ᴺ', 'O' => 'ᴼ', 'P' => 'ᴾ', 'R' => 'ᴿ',
    'T' => 'ᵀ', 'U' => 'ᵁ', 'V' => 'ⱽ', 'W' => 'ᵂ',
);

our %SUBSCRIPTS is export = (
    '0' => '₀', '1' => '₁', '2' => '₂', '3' => '₃', '4' => '₄',
    '5' => '₅', '6' => '₆', '7' => '₇', '8' => '₈', '9' => '₉',
    '+' => '₊', '-' => '₋', '=' => '₌', '(' => '₍', ')' => '₎',
    'a' => 'ₐ', 'e' => 'ₑ', 'h' => 'ₕ', 'i' => 'ᵢ', 'j' => 'ⱼ',
    'k' => 'ₖ', 'l' => 'ₗ', 'm' => 'ₘ', 'n' => 'ₙ', 'o' => 'ₒ',
    'p' => 'ₚ', 'r' => 'ᵣ', 's' => 'ₛ', 't' => 'ₜ', 'u' => 'ᵤ',
    'v' => 'ᵥ', 'x' => 'ₓ',
);

our %LATEX-SYMBOLS is export = (
    # Greek lowercase
    '\alpha'      => 'α', '\beta'       => 'β', '\gamma'      => 'γ',
    '\delta'      => 'δ', '\epsilon'    => 'ϵ', '\varepsilon' => 'ε',
    '\zeta'       => 'ζ', '\eta'        => 'η', '\theta'      => 'θ',
    '\vartheta'   => 'ϑ', '\iota'       => 'ι', '\kappa'      => 'κ',
    '\lambda'     => 'λ', '\mu'         => 'μ', '\nu'         => 'ν',
    '\xi'         => 'ξ', '\omicron'    => 'ο', '\pi'         => 'π',
    '\varpi'      => 'ϖ', '\rho'        => 'ρ', '\varrho'     => 'ϱ',
    '\sigma'      => 'σ', '\varsigma'   => 'ς', '\tau'        => 'τ',
    '\upsilon'    => 'υ', '\phi'        => 'ϕ', '\varphi'     => 'φ',
    '\chi'        => 'χ', '\psi'        => 'ψ', '\omega'      => 'ω',

    # Greek uppercase
    '\Gamma'      => 'Γ', '\Delta'      => 'Δ', '\Theta'      => 'Θ',
    '\Lambda'     => 'Λ', '\Xi'         => 'Ξ', '\Pi'         => 'Π',
    '\Sigma'      => 'Σ', '\Upsilon'    => 'Υ', '\Phi'        => 'Φ',
    '\Psi'        => 'Ψ', '\Omega'      => 'Ω',

    # Raku delimiters & quotes (explicitly mentioned in rakudo#3831)
    '\guillemotleft'  => '«', '\laquo' => '«',
    '\guillemotright' => '»', '\raquo' => '»',
    '\ll'             => '≪', '\gg'    => '≫',
    '\langle'         => '⟨', '\rangle' => '⟩',
    '\lceil'          => '⌈', '\rceil'  => '⌉',
    '\lfloor'         => '⌊', '\rfloor' => '⌋',

    # Raku set & bag operators
    '\in'         => '∈', '\notin'      => '∉',
    '\ni'         => '∋', '\notni'      => '∌',
    '\subset'     => '⊂', '\supset'     => '⊃',
    '\subseteq'   => '⊆', '\supseteq'   => '⊇',
    '\nsubseteq'  => '⊈', '\nsupseteq'  => '⊉',
    '\cup'        => '∪', '\cap'        => '∩',
    '\setminus'   => '∖', '\emptyset'   => '∅',
    '\uplus'      => '⊎', '\sqcap'      => '⊓',
    '\sqcup'      => '⊔',

    # Arithmetic, comparison & logic
    '\times'      => '×', '\div'        => '÷',
    '\pm'         => '±', '\mp'         => '∓',
    '\cdot'       => '·', '\circ'       => '∘',
    '\oplus'      => '⊕', '\otimes'     => '⊗',
    '\le'         => '≤', '\leq'        => '≤',
    '\ge'         => '≥', '\geq'        => '≥',
    '\ne'         => '≠', '\neq'        => '≠',
    '\approx'     => '≈', '\equiv'      => '≡',
    '\cong'       => '≅', '\sim'        => '∼',
    '\simeq'      => '≃', '\propto'     => '∝',
    '\forall'     => '∀', '\exists'     => '∃',
    '\nexists'    => '∄', '\neg'        => '¬',
    '\land'       => '∧', '\lor'        => '∨',
    '\top'        => '⊤', '\bot'        => '⊥',
    '\vdash'      => '⊢', '\models'     => '⊨',

    # Calculus, sums & constants
    '\infty'      => '∞', '\sqrt'       => '√',
    '\cbrt'       => '∛', '\sum'        => '∑',
    '\prod'       => '∏', '\coprod'     => '∐',
    '\int'        => '∫', '\iint'       => '∬',
    '\iiint'      => '∭', '\oint'       => '∮',
    '\partial'    => '∂', '\nabla'      => '∇',
    '\euler'      => 'ℯ', '\hbar'       => 'ℏ',
    '\aleph'      => 'ℵ',

    # Arrows
    '\to'             => '→', '\rightarrow'     => '→',
    '\leftarrow'      => '←', '\leftrightarrow' => '↔',
    '\Rightarrow'     => '⇒', '\Leftarrow'      => '⇐',
    '\Leftrightarrow' => '⇔', '\iff'            => '⇔',
    '\mapsto'         => '↦', '\uparrow'        => '↑',
    '\downarrow'      => '↓', '\updownarrow'    => '↕',
    '\nearrow'        => '↗', '\searrow'        => '↘',
    '\swarrow'        => '↙', '\nwarrow'        => '↖',

    # Blackboard bold
    '\bbN' => 'ℕ', '\bbZ' => 'ℤ', '\bbQ' => 'ℚ',
    '\bbR' => 'ℝ', '\bbC' => 'ℂ', '\bbH' => 'ℍ',

    # Ellipses, fractions & miscellaneous
    '\dots'      => '…', '\ldots'    => '…', '\cdots' => '⋯',
    '\vdots'     => '⋮', '\ddots'    => '⋱',
    '\1/2'       => '½', '\1/3'      => '⅓', '\2/3'   => '⅔',
    '\1/4'       => '¼', '\3/4'      => '¾',
    '\deg'       => '°', '\prime'    => '′', '\dprime' => '″',
    '\dagger'    => '†', '\ddagger'  => '‡',
    '\checkmark' => '✓', '\ballotx'  => '✗',
    '\star'      => '★', '\bullet'   => '•',
);

#| Convert a `\^...` or `\_...` sequence into Unicode superscripts / subscripts.
our sub convert-script(Str:D $token --> Str) is export {
    if $token.starts-with('\^') && $token.chars > 2 {
        my @chars = $token.substr(2).comb;
        return Nil unless @chars.all ~~ %SUPERSCRIPTS;
        return @chars.map({ %SUPERSCRIPTS{$_} }).join;
    }
    if $token.starts-with('\_') && $token.chars > 2 {
        my @chars = $token.substr(2).comb;
        return Nil unless @chars.all ~~ %SUBSCRIPTS;
        return @chars.map({ %SUBSCRIPTS{$_} }).join;
    }
    Nil
}

#| Look up an exact LaTeX abbreviation (including dynamic \^... and \_...).
our sub lookup-latex-symbol(Str:D $token, :%extra = {} --> Str) is export {
    return %extra{$token} if %extra{$token}:exists;
    return %LATEX-SYMBOLS{$token} if %LATEX-SYMBOLS{$token}:exists;
    convert-script($token)
}

#| Return sorted Pair list of (latex => unicode) matching a prefix.
our sub prefix-matches(Str:D $prefix, :%extra = {} --> List) is export {
    my %merged = |%LATEX-SYMBOLS, |%extra;
    %merged.pairs
        .grep(*.key.starts-with($prefix))
        .sort(*.key)
        .List
}

#| Reverse lookup: find all LaTeX abbreviations that produce a given Unicode string.
our sub reverse-lookup(Str:D $unicode, :%extra = {} --> List) is export {
    my %merged = |%LATEX-SYMBOLS, |%extra;
    my @found = %merged.pairs.grep(*.value eq $unicode).map(*.key).sort;

    # Also check pure superscript / subscript strings
    if $unicode.chars > 0 {
        state %rev-sup = %SUPERSCRIPTS.antipairs;
        state %rev-sub = %SUBSCRIPTS.antipairs;
        my @comb = $unicode.comb;
        if @comb.all ~~ %rev-sup {
            @found.push: '\^' ~ @comb.map({ %rev-sup{$_} }).join;
        }
        if @comb.all ~~ %rev-sub {
            @found.push: '\_' ~ @comb.map({ %rev-sub{$_} }).join;
        }
    }

    @found.unique.sort.List
}
