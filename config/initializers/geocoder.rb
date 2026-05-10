# frozen_string_literal: true

Geocoder.configure(
  # Geocoding service
  lookup: :nominatim,

  # IP address geocoding service
  # ip_lookup: :ipinfo_io,

  # API key for geocoding service
  # api_key: nil,

  # Language to use (e.g. 'en', 'id')
  language: "id",

  # HTTP headers (OSM requires a User-Agent)
  http_headers: { "User-Agent" => "InnovativeFlexibility-Outlets-Geocoding" },

  # Timeout in seconds
  timeout: 5,

  # Use HTTPS for lookup requests? (if supported)
  use_https: true,

  # Exceptions that should not be rescued by default
  # (if you want to implement custom error handling);
  # supports SocketError and Timeout::Error
  # always_raise: [],

  # Calculation options
  units: :km, # :km for kilometers or :mi for miles
  distances: :linear # :linear or :spherical

  # Data caching and persistence
  # cache: Redis.new, # cache object (must respond to #[], #[]=, and #del)
  # cache_prefix: 'geocoder:', # prefix (string) to use for all cache keys

  # Store geocoding results in a model
  # street_address: :address,
  # latitude: :lat,
  # longitude: :long
)
