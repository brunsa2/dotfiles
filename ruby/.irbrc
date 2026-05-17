# IRB defaults: persistent history, autocomplete, colored output.
require 'irb/completion'

IRB.conf[:HISTORY_FILE] = "#{ENV['HOME']}/.irb_history"
IRB.conf[:SAVE_HISTORY] = 10000
IRB.conf[:USE_AUTOCOMPLETE] = true
IRB.conf[:USE_COLORIZE] = true
