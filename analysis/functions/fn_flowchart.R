################################################################################
## Annotated flowchart of the diabetes algorithms
# 1. Counts the patients following each arrow (edge) of the algorithm flowchart, using the step_ columns created by fn_diabetes_algorithm(), plus the patients in each final diabetes category (cat_diabetes)
# 2. Checks that the edge counts add up to the final category counts
# 3. Applies statistical disclosure control (SDC): midpoint 6 rounding
# 4. Writes the rounded counts table (.csv) and fills the rounded counts into the algorithm's SVG flowchart template (.svg)
################################################################################

roundmid_any <- function(x, to = 6) {
  # like ceiling_any, but centers on (integer) midpoint of the rounding points
  if (to == 0) {
    return(x)
  }
  ceiling(x / to) * to - floor(to / 2) * (x != 0)
}

# Unrounded counts for the input dataset, each edge and each final category
# - data: output of fn_diabetes_algorithm(), incl. step_ and cat_diabetes
# - edges: data.frame with columns key, step, answer, target, description
# - categories: all possible values of cat_diabetes
fn_flowchart_counts <- function(data, edges, categories) {
  missing_steps <- setdiff(unique(edges$step), names(data))
  if (length(missing_steps) > 0) {
    stop(paste(
      "Flowchart: the following step columns are missing:",
      paste(missing_steps, collapse = ", ")
    ))
  }

  n_total <- nrow(data)

  total <- data.frame(
    key = "total",
    description = "Input dataset",
    n = n_total,
    denominator = n_total
  )

  # Patients following an edge: answer to that step. Denominator: all patients who reached that step (the step_ column is NA for everyone else)
  edge_counts <- data.frame(
    key = edges$key,
    description = edges$description,
    n = vapply(
      seq_len(nrow(edges)),
      function(i) sum(data[[edges$step[i]]] == edges$answer[i], na.rm = TRUE),
      numeric(1)
    ),
    denominator = vapply(
      edges$step,
      function(step) sum(!is.na(data[[step]])),
      numeric(1)
    )
  )

  final_counts <- data.frame(
    key = paste0("final_", categories),
    description = paste0("Final category: ", categories),
    n = vapply(
      categories,
      function(cat) sum(data$cat_diabetes == cat, na.rm = TRUE),
      numeric(1)
    ),
    denominator = n_total
  )

  # Consistency checks on the unrounded counts (only pass/fail is printed, no numbers)
  for (cat in categories) {
    n_edges <- sum(edge_counts$n[edges$target %in% cat])
    n_final <- final_counts$n[final_counts$key == paste0("final_", cat)]
    if (n_edges != n_final) {
      warning(paste0(
        "Flowchart check failed: the edges ending in '",
        cat,
        "' do not add up to the number of patients classified as '",
        cat,
        "'"
      ))
    }
  }
  if (sum(final_counts$n) != n_total) {
    warning(
      "Flowchart check failed: the final categories do not add up to the input dataset"
    )
  }
  print("Flowchart consistency checks done")

  rbind(total, edge_counts, final_counts)
}

# Midpoint 6 rounding of counts and denominators; percentages are derived from the rounded values, so only the rounded counts can be recovered from them
fn_flowchart_sdc <- function(counts) {
  data.frame(
    key = counts$key,
    description = counts$description,
    n_midpoint6 = roundmid_any(counts$n, to = 6),
    denominator_midpoint6 = roundmid_any(counts$denominator, to = 6)
  ) %>%
    mutate(
      pct_midpoint6_derived = ifelse(
        denominator_midpoint6 > 0,
        round(100 * n_midpoint6 / denominator_midpoint6, 2),
        NA_real_
      )
    )
}

# Replace the {{<key>_n}} and {{<key>_pct}} placeholders in the SVG template, and {{generated_date}} with the date the flowchart is created
fn_flowchart_svg <- function(counts_sdc, template_path) {
  svg <- paste(readLines(template_path, warn = FALSE), collapse = "\n")
  svg <- gsub("{{generated_date}}", format(Sys.Date(), "%Y-%m-%d"), svg, fixed = TRUE)

  n_str <- formatC(counts_sdc$n_midpoint6, format = "d", big.mark = ",")
  pct_str <- ifelse(
    is.na(counts_sdc$pct_midpoint6_derived),
    "-",
    sprintf("%.2f%%", counts_sdc$pct_midpoint6_derived)
  )
  for (i in seq_len(nrow(counts_sdc))) {
    svg <- gsub(
      paste0("{{", counts_sdc$key[i], "_n}}"),
      n_str[i],
      svg,
      fixed = TRUE
    )
    svg <- gsub(
      paste0("{{", counts_sdc$key[i], "_pct}}"),
      pct_str[i],
      svg,
      fixed = TRUE
    )
  }

  unfilled <- unique(regmatches(svg, gregexpr("\\{\\{[A-Za-z0-9_]+\\}\\}", svg))[[1]])
  if (length(unfilled) > 0) {
    warning(paste(
      "Flowchart: placeholders without a count:",
      paste(unfilled, collapse = ", ")
    ))
  }
  svg
}

# Wrapper: counts, SDC, and writes <output_stem>_counts.csv and <output_stem>.svg
fn_flowchart <- function(
  data,
  edges_path,
  template_path,
  categories,
  output_stem
) {
  edges <- read.csv(
    edges_path,
    stringsAsFactors = FALSE,
    na.strings = "",
    colClasses = "character"
  )
  counts <- fn_flowchart_counts(data, edges, categories)
  counts_sdc <- fn_flowchart_sdc(counts)

  write.csv(
    counts_sdc,
    paste0(output_stem, "_counts.csv"),
    row.names = FALSE,
    na = ""
  )
  writeLines(
    fn_flowchart_svg(counts_sdc, template_path),
    paste0(output_stem, ".svg")
  )
  print(paste0(
    "Flowchart saved: ",
    output_stem,
    ".svg and ",
    output_stem,
    "_counts.csv"
  ))
  invisible(counts_sdc)
}
