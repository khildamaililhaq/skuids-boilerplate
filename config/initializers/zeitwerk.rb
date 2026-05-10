# frozen_string_literal: true

# Configure Zeitwerk to ignore tab subdirectories
# These directories contain plain Ruby data (arrays/hashes), not classes,
# so Zeitwerk should not try to autoload them
Rails.autoloaders.main.ignore(
  Rails.root.join("app/tabs/definitions"),
  Rails.root.join("app/tabs/paths")
)
