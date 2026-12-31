# Loaded before Citri. On localhost it refuses requests addressed to any other
# host name, but llama-swap passes on the name the client used.
require 'citri/server'

Citri::Server.define_singleton_method(:local_authority?) { |_host| true }
