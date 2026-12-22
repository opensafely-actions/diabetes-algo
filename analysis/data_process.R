################################################################################
## Entry point of the diabetes-algo reusable action (see action.yaml)
# 1. Reads the --algorithm argument from the command line
# 2. Reads "algorithm" from the YAML config, which takes precedence
# 3. Otherwise, uses the default algorithm (Eastwood)
# 4. Checks that the algorithm name is valid
# 5. Runs the selected algorithm:
#    - Eastwood (default): analysis/Eastwood/data_process_Eastwood.R
#    - DDSC:               analysis/DDSC/data_process_DDSC.R
################################################################################

algorithm_paths <- list(
  eastwood = c("analysis", "Eastwood", "data_process_Eastwood.R"),
  ddsc     = c("analysis", "DDSC", "data_process_DDSC.R")
)
default_algorithm <- "eastwood"

args <- commandArgs(trailingOnly = TRUE)

# Return the value of a flag-style argument (--name=value or --name value), or NULL
get_arg_value <- function(args, name) {
  flag <- paste0("--", name)
  for (i in seq_along(args)) {
    if (startsWith(args[i], paste0(flag, "="))) {
      return(sub(paste0("^", flag, "="), "", args[i]))
    }
    if (args[i] == flag && i < length(args)) {
      return(args[i + 1])
    }
  }
  NULL
}

# 1. Read the algorithm from the command line argument
algorithm <- get_arg_value(args, "algorithm")

# 2. Read "algorithm" from the YAML config, which overrides the command line
#    (same precedence as in the data_process scripts: modifyList(opt, config))
config_json <- get_arg_value(args, "config")
if (!is.null(config_json) && config_json != "") {
  config <- jsonlite::fromJSON(config_json)
  if (!is.null(config$algorithm)) {
    algorithm <- config$algorithm
  }
}

# 3. Otherwise, use the default algorithm
if (is.null(algorithm)) {
  algorithm <- default_algorithm
  print(paste0("No --algorithm provided, using default: ", algorithm))
}

# 4. Check that the algorithm name is valid (case-insensitive)
algorithm <- tolower(trimws(as.character(algorithm)))
if (!algorithm %in% names(algorithm_paths)) {
  stop(
    "Invalid --algorithm '", algorithm, "'. Valid options are: ",
    paste(names(algorithm_paths), collapse = ", "), " (case-insensitive)"
  )
}

# 5. Run the selected algorithm
print(paste0("Running diabetes algorithm: ", algorithm))
source(do.call(here::here, as.list(algorithm_paths[[algorithm]])))
