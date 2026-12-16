# MTH6134 Statistical Modelling II - Group project, Part 2
# Exploratory data analysis of the Midland Premier League 2023/24.
# The data are simulated and the analysis here is descriptive, not a fitted model.
# Run from the main project folder: Rscript code/eda_figures.R
# CSVs can be in the main folder or in data/. Explicit paths can also be supplied:
# Rscript code/eda_figures.R path/to/league_players.csv path/to/ashford_matches.csv [path/to/ashford_matches_individual.csv]
# Everything uses base R, so no extra packages are needed.

main <- function() {
  # 1. Find and read the data
  # Accept file paths from the terminal if they have been supplied.
  args <- commandArgs(trailingOnly = TRUE)
  if (!length(args) %in% c(0L, 2L, 3L)) {
    stop('Supply zero, two, or three CSV paths.', call. = FALSE)
  }
  # Look in data/ and the project folder first, then search other subfolders.
  # Use the exact filename so the individual match data are not confused with
  # the group project data.
  locate <- function(filename, optional = FALSE) {
    common <- file.path(c('data', '.'), filename)
    found <- common[file.exists(common)]
    if (!length(found)) {
      found <- list.files('.', pattern = paste0('^', sub('[.]csv$', '[.]csv', filename), '$'),
                          recursive = TRUE, full.names = TRUE)
      found <- found[!grepl('(^|/)(outputs|[.]git|renv)(/|$)', found)]
    }
    # Convert to absolute paths so the same file is not counted twice.
    found <- unique(normalizePath(found, mustWork = TRUE))
    if (!length(found) && optional) return(NULL)
    if (length(found) != 1L) stop('Cannot uniquely locate ', filename,
                                  '; provide its path explicitly.', call. = FALSE)
    found
  }
  # The two official CSVs are required; the individual CSV is optional.
  paths <- if (length(args)) args[1:2] else c(locate('league_players.csv'), locate('ashford_matches.csv'))
  extra_path <- if (length(args) == 3L) args[3] else if (!length(args)) locate('ashford_matches_individual.csv', TRUE) else NULL
  # Use the same import checks for each dataset to keep things consistent.
  read_data <- function(path, expected) {
    d <- read.csv(path, stringsAsFactors = FALSE, check.names = FALSE,
                  na.strings = c('', 'NA', 'N/A', 'NaN', 'NULL'), strip.white = TRUE)
    # Check the column names against the data brief before using them.
    if (anyDuplicated(names(d)) || !setequal(names(d), expected)) {
      stop('Unexpected columns in ', path, '. Expected: ', paste(expected, collapse = ', '), call. = FALSE)
    }
    # Put columns in the expected order and treat blank or missing-value
    # labels as NA, including those with extra spaces.
    d <- d[expected]
    d[] <- lapply(d, function(x) {
      if (is.character(x)) {
        x <- trimws(x)
        x[toupper(x) %in% c('', 'NA', 'N/A', 'NAN', 'NULL')] <- NA_character_
      }
      x
    })
    if (!nrow(d)) stop('Empty dataset: ', path, call. = FALSE)
    d
  }
  # These are the eight player variables and four match variables in the brief.
  player_vars <- c('team', 'position', 'age', 'minutes_played', 'training_load', 'prev_injuries', 'bmi', 'injured')
  match_vars <- c('home_away', 'goals_scored', 'goals_conceded', 'opponent_rank')
  players <- read_data(paths[1], player_vars)
  matches <- read_data(paths[2], match_vars)
  extra <- if (!is.null(extra_path)) read_data(extra_path, c(match_vars, 'shots_on_target', 'possession')) else NULL
  
  # 2. Check the data against the report and the university brief
  # Classify variables by what they measure. For example, training load is
  # ordinal even though R reads it as a number; injury status is binary.
  player_types <- setNames(c('Nominal', 'Nominal', 'Discrete', 'Discrete', 'Ordinal', 'Count', 'Continuous', 'Binary'), player_vars)
  match_types <- setNames(c('Nominal', 'Count', 'Count', 'Ordinal'), match_vars)
  extra_types <- c(match_types, shots_on_target = 'Count', possession = 'Continuous')
  # Small helper functions for checking ranges, whole numbers and categories.
  valid_num <- function(x, lower = -Inf, upper = Inf, integer = FALSE) {
    is.numeric(x) && all(is.finite(x)) && all(x >= lower & x <= upper) &&
      (!integer || all(x == floor(x)))
  }
  valid_cat <- function(x, levels) all(!is.na(x)) && all(x %in% levels)
  distinct <- function(x) length(unique(x[!is.na(x)]))
  missing <- function(d) sum(is.na(d))
  levels_load <- 1:5
  venues <- c('Home', 'Away')
  # In a league of 24 clubs, Ashford should play 23 home and 23 away fixtures.
  fixture_counts <- table(factor(matches$home_away, levels = venues))
  # Different matches can have the same score. Instead, check that each
  # combination of venue and opponent rank occurs only once.
  fixture_unique <- !anyDuplicated(matches[c('home_away', 'opponent_rank')])
  # Make sure the set of opponents is the same at home and away.
  rank_home <- sort(unique(matches$opponent_rank[matches$home_away %in% 'Home']))
  rank_away <- sort(unique(matches$opponent_rank[matches$home_away %in% 'Away']))
  # Training load should contain only whole-number scores from 1 to 5.
  load_ok <- valid_num(players$training_load, 1, 5, TRUE)
  load_values <- if (is.numeric(players$training_load)) players$training_load[is.finite(players$training_load)] else numeric()
  min_load <- if (length(load_values)) min(load_values) else NA_real_
  max_load <- if (length(load_values)) max(load_values) else NA_real_
  # Compare the observed results with the expected values. The expected
  # values come from the brief and the checks are calculated from the CSVs.
  check <- function(label, observed, expected, ok = identical(as.character(observed), as.character(expected))) {
    data.frame(Check = label, Observed = as.character(observed), Expected = as.character(expected),
               Status = if (isTRUE(ok)) 'PASS' else 'FAIL', stringsAsFactors = FALSE)
  }
  # Collect all the checks into one table so any problems can be spotted easily.
  checks <- do.call(rbind, list(
    check('Player rows', nrow(players), 620),
    check('Distinct clubs', distinct(players$team), 24),
    check('Match rows', nrow(matches), 46),
    check('Missing player cells', missing(players), 0),
    check('Missing match cells', missing(matches), 0),
    check('Training load minimum', min_load, 1),
    check('Training load maximum', max_load, 5),
    check('Training load valid and all five levels observed', load_ok && setequal(load_values, levels_load), TRUE),
    check('Valid position codes', valid_cat(players$position, c('GK', 'DEF', 'MID', 'FWD')), TRUE),
    check('Valid binary injury outcome', valid_num(players$injured, 0, 1, TRUE), TRUE),
    check('Positive whole-year ages', valid_num(players$age, 1, Inf, TRUE), TRUE),
    check('Non-negative whole-number minutes', valid_num(players$minutes_played, 0, Inf, TRUE), TRUE),
    check('Non-negative previous injury counts', valid_num(players$prev_injuries, 0, Inf, TRUE), TRUE),
    check('Positive finite BMI', valid_num(players$bmi, .Machine$double.eps), TRUE),
    check('Valid venue labels', valid_cat(matches$home_away, venues), TRUE),
    check('Home fixtures', unname(fixture_counts['Home']), 23),
    check('Away fixtures', unname(fixture_counts['Away']), 23),
    check('Non-negative goals scored', valid_num(matches$goals_scored, 0, Inf, TRUE), TRUE),
    check('Non-negative goals conceded', valid_num(matches$goals_conceded, 0, Inf, TRUE), TRUE),
    check('Opponent ranks in 1-24', valid_num(matches$opponent_rank, 1, 24, TRUE), TRUE),
    check('No repeated venue/opponent fixture keys', fixture_unique, TRUE),
    check('Same 23 opponents at home and away', length(rank_home) == 23L && identical(rank_home, rank_away), TRUE)
  ))
  
  # 3. Set up the output folders and save the validation results
  # Use relative paths so the script works for other members of the group.
  out_dir <- file.path('outputs', 'model_results')
  fig_dir <- file.path('outputs', 'graphs')
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
  write.csv(checks, file.path(out_dir, 'eda_checks.csv'), row.names = FALSE)
  # Do not continue with the summaries if the main datasets fail a check.
  # Save the failed checks first so we can identify what needs correcting.
  if (any(checks$Status == 'FAIL')) {
    writeLines(c('DATA VALIDATION FAILED: inspect inputs before interpreting EDA.',
                 capture.output(print(checks, row.names = FALSE))), file.path(out_dir, 'eda_summary.txt'))
    stop('One or more official data checks failed; see eda_summary.txt.', call. = FALSE)
  }
  
  # 4. Summarise every variable
  # For numeric variables, calculate the mean, standard deviation and the
  # five-number summary (minimum, Q1, median, Q3 and maximum).
  # For nominal variables such as club, a mean would not make sense, so
  # report the number of distinct values and the most frequent category instead.
  summary_table <- function(d, types, dataset) {
    do.call(rbind, lapply(names(d), function(nm) {
      # x is the full column; z contains just the non-missing observations.
      x <- d[[nm]]; z <- x[!is.na(x)]; kind <- unname(types[nm])
      numeric_summary <- is.numeric(z) && kind != 'Nominal' && length(z) > 0L
      # R type 7 is the default method used by quantile().
      qs <- if (numeric_summary) unname(quantile(z, c(0, .25, .5, .75, 1), type = 7)) else rep(NA_real_, 5)
      tab <- table(z)
      # Keep all tied modes rather than choosing one arbitrarily.
      modes <- if (length(tab) && kind %in% c('Nominal', 'Binary', 'Ordinal')) paste(names(tab)[tab == max(tab)], collapse = '; ') else NA_character_
      data.frame(Dataset = dataset, Variable = nm, Type = kind, N = length(x),
                 Missing = sum(is.na(x)), Distinct = distinct(x),
                 Mean = if (numeric_summary) mean(z) else NA_real_,
                 SD = if (numeric_summary && length(z) > 1L) sd(z) else NA_real_,
                 Min = qs[1], Q1 = qs[2], Median = qs[3], Q3 = qs[4], Max = qs[5], Mode = modes,
                 stringsAsFactors = FALSE)
    }))
  }
  # Counts and percentages are useful for comparing categories, including
  # injury status, playing position and the five levels of training load.
  frequency_table <- function(d, types, dataset) {
    vars <- names(types)[types %in% c('Nominal', 'Ordinal', 'Binary', 'Count')]
    do.call(rbind, lapply(vars, function(nm) {
      tab <- table(d[[nm]], useNA = 'ifany')
      data.frame(Dataset = dataset, Variable = nm, Level = names(tab), Count = as.integer(tab),
                 Percent = 100 * as.numeric(tab) / nrow(d), stringsAsFactors = FALSE)
    }))
  }
  # Combine the player and match summaries, keeping the dataset labels.
  summaries <- rbind(summary_table(players, player_types, 'Players'), summary_table(matches, match_types, 'Matches'))
  frequencies <- rbind(frequency_table(players, player_types, 'Players'), frequency_table(matches, match_types, 'Matches'))
  write.csv(summaries, file.path(out_dir, 'eda_variable_summary.csv'), row.names = FALSE, na = '')
  write.csv(frequencies, file.path(out_dir, 'eda_frequencies.csv'), row.names = FALSE)
  
  # 5. Explore injury patterns and match performance
  # Calculate the injury rate within each group rather than using all 620
  # players as the denominator for every category.
  injury_by <- function(group, levels) {
    do.call(rbind, lapply(levels, function(g) {
      # Injury is coded 1 or 0, so summing it gives the number injured.
      y <- players$injured[group == g]; n <- length(y); k <- sum(y)
      data.frame(Group = g, Players = n, Injured = k, Not_injured = n-k,
                 Injured_pct = if (n) 100*k/n else NA_real_)
    }))
  }
  # These comparisons are unadjusted; they do not control for age, minutes
  # played or any of the other variables used in the later regression.
  by_load <- injury_by(players$training_load, levels_load)
  by_position <- injury_by(players$position, c('GK', 'DEF', 'MID', 'FWD'))
  by_previous <- injury_by(players$prev_injuries, sort(unique(players$prev_injuries)))
  # Check how many players are represented in each club.
  club_sizes <- sort(table(players$team))
  # A positive goal difference is a win, zero is a draw and negative is a loss.
  # Compare goals per match as well as total goals for each venue.
  by_venue <- do.call(rbind, lapply(venues, function(v) {
    d <- matches[matches$home_away == v, ]; delta <- d$goals_scored - d$goals_conceded
    data.frame(Venue = v, Matches = nrow(d), Wins = sum(delta > 0), Draws = sum(delta == 0), Losses = sum(delta < 0),
               Goals_scored = sum(d$goals_scored), Goals_conceded = sum(d$goals_conceded),
               Mean_scored = mean(d$goals_scored), Mean_conceded = mean(d$goals_conceded))
  }))
  write.csv(by_load, file.path(out_dir, 'eda_injury_by_training_load.csv'), row.names = FALSE)
  write.csv(by_venue, file.path(out_dir, 'eda_matches_by_venue.csv'), row.names = FALSE)
  
  # 6. Check the individual CSV separately, if available
  # The extra variables (shots on target and possession) are not in the group
  # data brief. Keep them out of the main analysis to avoid counting fixtures twice.
  if (!is.null(extra)) {
    # Compare the four shared columns in their original row order.
    shared_match <- isTRUE(all.equal(matches, extra[match_vars], check.attributes = FALSE, tolerance = 0))
    supplemental_checks <- do.call(rbind, list(
      check('Supplementary rows', nrow(extra), 46),
      check('Supplementary missing cells', missing(extra), 0),
      check('Shared columns match official fixtures in order', shared_match, TRUE),
      check('Shots on target non-negative integers', valid_num(extra$shots_on_target, 0, Inf, TRUE), TRUE),
      check('Possession in 0-100 percent', valid_num(extra$possession, 0, 100), TRUE)
    ))
    writeLines(c('SUPPLEMENTARY INDIVIDUAL DATASET (not used in group EDA)',
                 capture.output(print(supplemental_checks, row.names = FALSE)),
                 '', 'Variable summaries:',
                 capture.output(print(summary_table(extra, extra_types, 'Individual'), row.names = FALSE, digits = 5, na.print = '--'))),
               file.path(out_dir, 'eda_individual_check.txt'))
    if (any(supplemental_checks$Status == 'FAIL')) warning('Supplementary checks failed; see eda_individual_check.txt.', call. = FALSE)
  }
  # Additional exploratory analysis for Q2 and Q3
  
  # Q2: Goals scored by venue and opponent rank
  goals_summary <- do.call(rbind, lapply(venues, function(v) {
    y <- matches$goals_scored[matches$home_away == v]
    data.frame(
      Venue = v,
      Mean = mean(y),
      Variance = var(y),
      Scoreless = sum(y == 0),
      Maximum = max(y)
    )
  }))
  
  write.csv(goals_summary,
            file.path(out_dir, 'eda_goals_summary.csv'),
            row.names = FALSE)
  
  # Q3: Extend the exploratory analysis in q3_minutes.R
  minutes_summary <- do.call(rbind,
                             lapply(sort(unique(players$position)), function(p) {
                               y <- players$minutes_played[players$position == p]
                               data.frame(
                                 Position = p,
                                 Players = length(y),
                                 Mean = mean(y),
                                 Median = median(y),
                                 SD = sd(y),
                                 Minimum = min(y),
                                 Maximum = max(y)
                               )
                             }))
  
  write.csv(minutes_summary,
            file.path(out_dir, 'eda_minutes_by_position.csv'),
            row.names = FALSE)
  # 7. Write the main EDA report
  # capture.output() collects the printed tables into a text file that the
  # group can use to cross-check the numbers in the written report.
  lines <- capture.output({
    cat('MTH6134 | EXPLORATORY DATA ANALYSIS\nMidland Premier League 2023/24 (simulated)\n\n')
    cat('Sources:', basename(paths[1]), 'and', basename(paths[2]), '\n')
    cat('Rows represent players and matches as stated in the data brief; no player IDs are available.\n')
    # Checksums help confirm that everyone is analysing the same CSV versions.
    cat('Input checksums (MD5):\n'); print(tools::md5sum(paths))
    cat('\nDATA VALIDATION\n'); print(checks, row.names = FALSE, right = FALSE)
    # Player IDs are not provided, so identical rows alone do not prove that
    # the same person was recorded twice. Report them without deleting them.
    cat('\nExact repeated player rows:', sum(duplicated(players)), '(not proof of duplicate identities)\n')
    cat('Exact repeated match rows:', sum(duplicated(matches)), '\n')
    cat('Opponent rank absent in both venues:', paste(setdiff(1:24, matches$opponent_rank), collapse = ', '), '\n')
    cat('Players per club: minimum', min(club_sizes), '; maximum', max(club_sizes), '\n')
    cat('\nALL 12 GROUP VARIABLES\n'); print(summaries, row.names = FALSE, digits = 5, na.print = '--', right = FALSE)
    cat('\n-- denotes not applicable. Quartiles use R type 7; SD uses n-1.\n')
    cat('Ordinal means/SDs describe numeric scores only; binary mean is the injury proportion.\n')
    cat('\nFREQUENCIES (percent of dataset rows)\n'); print(frequencies, row.names = FALSE, digits = 5, right = FALSE)
    cat(sprintf('\nOverall injured: %d/%d (%.2f%%)\n', sum(players$injured), nrow(players), 100*mean(players$injured)))
    cat('\nINJURY BY TRAINING LOAD\n'); print(by_load, row.names = FALSE, digits = 5)
    cat('\nINJURY BY POSITION\n'); print(by_position, row.names = FALSE, digits = 5)
    cat('\nINJURY BY PREVIOUS INJURIES\n'); print(by_previous, row.names = FALSE, digits = 5)
    cat('\nMATCHES BY VENUE\n'); print(by_venue, row.names = FALSE, digits = 5)
    cat('\nThese are unadjusted descriptive associations, not causal effects or model estimates.\n')
    cat('Individual CSV:', if (is.null(extra)) 'not supplied; not required' else 'checked separately in eda_individual_check.txt', '\n')
    # Include the R version and session details for reproducibility.
    cat('\nSESSION INFORMATION\n'); print(sessionInfo())
  })
  writeLines(lines, file.path(out_dir, 'eda_summary.txt'))
  
  # 8. Create the figures for the report
  # Save the figures at 300 dpi so the labels remain legible in the appendix.
  # Reuse the plotting function for consistent margins and image sizes.
  blue <- '#315D80'; teal <- '#167D83'; orange <- '#B65E31'
  save_plot <- function(filename, draw, width = 7, height = 4.5) {
    png(file.path(fig_dir, filename), width = width, height = height, units = 'in', res = 300)
    # Close the graphics device even if something goes wrong while plotting.
    on.exit(dev.off())
    par(mar = c(4.3, 4.6, 2.8, 1.1), mgp = c(2.7, .7, 0), las = 1, bty = 'l')
    draw()
  }
  # Figure 1: distribution of training load across the five possible scores.
  # Keep the levels in order and show the count above each bar.
  save_plot('eda_training_load.png', function() {
    counts <- table(factor(players$training_load, levels = levels_load))
    x <- barplot(counts, col = blue, border = NA, ylim = c(0, max(counts)*1.18),
                 main = 'Training load distribution', xlab = 'Weekly training load (1 = low, 5 = high)', ylab = 'Players')
    text(x, counts, labels = counts, pos = 3, cex = .85)
  })
  # Figure 2: number of players in each club. Horizontal bars leave more
  # space for the club names; the larger figure height helps with readability.
  save_plot('eda_players_by_club.png', function() {
    par(mar = c(4.2, 10.5, 2.8, 1.5))
    x <- barplot(club_sizes, horiz = TRUE, col = blue, border = NA, las = 1, cex.names = .75,
                 main = 'Players per club', xlab = 'Players', xlim = c(0, max(club_sizes)*1.15))
    text(club_sizes, x, labels = club_sizes, pos = 4, cex = .7)
  }, height = 7)
  # Figure 3: compare the proportion injured at each training load.
  # Show the numerator and denominator as group sizes are not equal.
  save_plot('eda_injury_by_training_load.png', function() {
    x <- barplot(by_load$Injured_pct, names.arg = by_load$Group, col = teal, border = NA,
                 ylim = c(0, max(10, max(by_load$Injured_pct)*1.3)), main = 'Observed injury proportion by training load',
                 xlab = 'Weekly training load', ylab = 'Players injured (%)')
    text(x, by_load$Injured_pct, labels = sprintf('%.1f%%\n(%d/%d)', by_load$Injured_pct, by_load$Injured, by_load$Players), pos = 3, cex = .8)
  })
  # Figure 4: compare the average goals scored and conceded at each venue.
  # Use side-by-side bars so differences are easier to see.
  save_plot('eda_goals_by_venue.png', function() {
    values <- rbind(by_venue$Mean_scored, by_venue$Mean_conceded)
    x <- barplot(values, beside = TRUE, names.arg = by_venue$Venue, col = c(blue, orange), border = NA,
                 ylim = c(0, max(values)*1.45), main = 'Average goals per match by venue',
                 xlab = 'Venue (23 fixtures each)', ylab = 'Goals per match')
    text(x, values, labels = sprintf('%.2f', values), pos = 3, cex = .85)
    legend('topright', c('Scored', 'Conceded'), fill = c(blue, orange), bty = 'n', cex = .85)
  })
  # Figure 5: Distribution of goals scored (Q2)
  save_plot('eda_goals_distribution.png', function() {
    counts <- table(factor(matches$goals_scored,
                           levels = 0:max(matches$goals_scored)))
    
    barplot(counts, col = blue, border = NA,
            main = 'Distribution of goals scored',
            xlab = 'Goals scored',
            ylab = 'Number of matches')
  })
  
  # Figure 6: Goals scored against opponent rank (Q2)
  save_plot('eda_goals_by_rank.png', function() {
    plot(matches$opponent_rank, matches$goals_scored,
         col = ifelse(matches$home_away == 'Home',
                      blue, orange),
         pch = ifelse(matches$home_away == 'Home', 19, 17),
         main = 'Goals scored against opponent rank',
         xlab = 'Opponent rank (1 = strongest)',
         ylab = 'Goals scored')
    
    legend('topleft', c('Home', 'Away'),
           col = c(blue, orange),
           pch = c(19, 17), bty = 'n')
  })
  
  # Figure 7: Distribution of minutes played (Q3)
  save_plot('eda_minutes_distribution.png', function() {
    hist(players$minutes_played,
         breaks = 20, col = blue, border = 'white',
         main = 'Distribution of minutes played',
         xlab = 'Minutes played',
         ylab = 'Number of players')
    
    abline(v = max(players$minutes_played),
           col = orange, lty = 2, lwd = 2)
  })
  
  # Figure 8: Minutes played by position (Q3)
  save_plot('eda_minutes_by_position.png', function() {
    boxplot(minutes_played ~ position,
            data = players, col = teal,
            main = 'Minutes played by position',
            xlab = 'Playing position',
            ylab = 'Minutes played')
  })
  # Print a short confirmation and the output locations once everything is saved.
  cat('All', nrow(checks), 'official checks passed.\nSummary:', file.path(out_dir, 'eda_summary.txt'), '\nFigures:', fig_dir, '\n')
  invisible(checks)
}

# Run the analysis when the script is sourced or executed.
main()
