Imgproxy.configure do |config|
  # Full URL to where your imgproxy lives.
  config.endpoint = ENV.fetch("IMGPROXY_ENDPOINT")
  # Hex-encoded signature key and salt
  config.key = ENV.fetch("IMGPROXY_KEY")
  config.salt = ENV.fetch("IMGPROXY_SALT")
  # encode url before sending image proxy request
  config.base64_encode_urls = true
  # when storage is in s3
  config.use_s3_urls = true
end
