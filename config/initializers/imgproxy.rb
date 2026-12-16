Imgproxy.configure do |config|
  # Full URL to where your imgproxy lives.
  config.endpoint = ENV["IMGPROXY_ENDPOINT"]
  # Hex-encoded signature key and salt
  config.key = ENV["IMGPROXY_KEY"]
  config.salt = ENV["IMGPROXY_SALT"]
  # encode url before sending image proxy request
  config.base64_encode_urls = true
  # for storage is in s3
  config.use_s3_urls = true
end
