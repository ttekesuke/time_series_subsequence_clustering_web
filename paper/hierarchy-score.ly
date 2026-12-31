\version "2.24.0"
#(set-global-staff-size 17)
\paper {
  page-breaking = #ly:one-page-breaking
  left-margin = 0\mm
  right-margin = 0\mm
  top-margin = 0.5\mm
  bottom-margin = -5.3\mm
  indent = 0
  line-width = 105\mm
  paper-width = 105\mm
  ragged-right = ##f
  ragged-last = ##f
  tagline = ##f
  system-system-spacing.basic-distance = #17.5
  system-system-spacing.minimum-distance = #17.5
  system-system-spacing.padding = #3
}
% All pitches are absolute. No metric grouping is implied.
phrase = { c'4 e' g' c'' g c' e' g' g'' g }
% The two systems have different inter-note spacings.
pairOne = \lyricmode { \markup \combine "64" \with-dimensions #'(0 . 0) #'(0 . 0) \translate #'(0 . -0.65) \override #'(thickness . 1.5) \draw-line #'(8.85 . 0) }
pairTwo = \lyricmode { \markup \combine "64" \with-dimensions #'(0 . 0) #'(0 . 0) \translate #'(0 . -0.65) \override #'(thickness . 1.5) \draw-line #'(7.75 . 0) }
\score {
  <<
    \new Lyrics \with { \override LyricText.font-size = #0 } \lyricmode {
      "1"4 "2" "3" "4" "5" "6" "7" "8" "9" "10"
      "11" "12" "13" "14" "15" "16" "17" "18" "19" "20" "21" "22"
    }
    \new Staff {
      \clef treble \cadenzaOn
      \phrase \bar "" \break
      \phrase e'4 g' \bar "|."
    }
    \new Lyrics \with {
      \override LyricText.font-size = #0
    } \lyricmode {
      "60"4 \pairOne "67" "72" "55" "60" \pairOne "67" "79" "55"
      "60" \pairTwo "67" "72" "55" "60" \pairTwo "67" "79" "55" \pairTwo "67"
    }
  >>
  \layout {
    \context { \Score \omit BarNumber }
    \context { \Staff \omit TimeSignature }
  }
}
