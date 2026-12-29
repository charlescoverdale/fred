# Style of the charts in README.md. Used only to draw them: not part of the package.
# Needs ggplot2 and ragg, and the Lato font (another font is used if it is missing).
library(ggplot2)

ink   <- "#1d2733"   # titles and the zero line
muted <- "#6b7684"   # subtitles, axes, sources
faint <- "#b8c1cb"   # series in the background
rule  <- "#e4e8ec"   # grid lines
blue  <- "#1f5c99"
red   <- "#c4442f"
green <- "#3d8168"
gold  <- "#c58a1c"
plum  <- "#7a5a8c"
sky   <- "#c9dbec"   # bands and areas

face <- if (nzchar(systemfonts::match_fonts("Lato")$path) &&
            grepl("Lato", systemfonts::match_fonts("Lato")$path)) "Lato" else "sans"

# Bold headline, grey line under it that says what is measured, and the source at the foot
words <- function(title, subtitle = NULL, source = NULL, width = 94) {
  fold <- function(x, w) if (is.null(x)) NULL else paste(strwrap(x, w), collapse = "\n")
  labs(title = fold(title, 68), subtitle = fold(subtitle, width),
       caption = if (!is.null(source)) paste("Source:", source), x = NULL, y = NULL)
}

theme_readme <- function(lines = c("y", "x", "none"), right = 12) {
  lines <- match.arg(lines)
  grid <- element_line(colour = rule, linewidth = 0.45)
  theme_minimal(base_size = 13, base_family = face) + theme(
    plot.title = element_text(face = "bold", size = 18, colour = ink, lineheight = 1.05, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 12.5, colour = muted, lineheight = 1.2, margin = margin(b = 14)),
    plot.caption = element_text(size = 9.5, colour = muted, hjust = 0, margin = margin(t = 12)),
    plot.title.position = "plot", plot.caption.position = "plot",
    axis.text = element_text(colour = muted, size = 11.5),
    axis.title = element_text(colour = muted, size = 11.5),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = if (lines == "x") grid else element_blank(),
    panel.grid.major.y = if (lines == "y") grid else element_blank(),
    legend.position = "none",
    strip.text = element_text(face = "bold", size = 12.5, colour = ink, hjust = 0),
    plot.background = element_rect(fill = "white", colour = NA),
    plot.margin = margin(16, right, 12, 16)
  )
}

# A name in bold beside the end of a line, in the colour of the line. `right` in
# theme_readme() leaves the room, and coord_cartesian(clip = "off") lets it show.
tag <- function(x, y, label, colour = ink, hjust = 0, vjust = 0.5, size = 4.1, bold = TRUE, ...) {
  annotate("text", x = x, y = y, label = label, colour = colour, hjust = hjust, vjust = vjust,
           size = size, family = face, fontface = if (bold) "bold" else "plain", lineheight = 1, ...)
}
minus <- function(x) gsub("-", "\u2212", x)
last <- function(x) x[length(x)]
