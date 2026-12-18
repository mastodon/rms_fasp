module Dev
  class EnvGenerator < Rails::Generators::Base
    desc "Generate a new .env.development file"
    def generate_development_env_file
      create_file ".env.development", <<~VARIABLES
        GARAGE_DEFAULT_ACCESS_KEY="GK#{SecureRandom.hex(16)}"
        GARAGE_DEFAULT_SECRET_KEY="#{SecureRandom.hex(32)}"
        GARAGE_DEFAULT_BUCKET="rms"
        GARAGE_RPC_SECRET="#{SecureRandom.hex(32)}"
        S3_BUCKET="rms"
        S3_FORCE_PATH_STYLE="true"
        AWS_REGION="garage"
        AWS_ENDPOINT_URL="http://localhost:3900"
        AWS_ACCESS_KEY_ID="${GARAGE_DEFAULT_ACCESS_KEY}"
        AWS_SECRET_ACCESS_KEY="${GARAGE_DEFAULT_SECRET_KEY}"
        IMGPROXY_USE_S3="true"
        IMGPROXY_S3_REGION="garage"
        IMGPROXY_S3_ENDPOINT="http://garage:3900"
        IMGPROXY_KEY="#{SecureRandom.hex(32)}"
        IMGPROXY_SALT="#{SecureRandom.hex(32)}"
        IMGPROXY_ENDPOINT="http://localhost:8080"
      VARIABLES
    end
  end
end
