module Fasp
  module Rms
    module V0
      class PublicMediaController < ApplicationController
        include UrlConcern

        skip_before_action :require_authentication
        before_action :check_signature

        def show
          img_proxy_url = parse_url_request
          set_x_accel_redirect_header(img_proxy_url)

          redirect_to img_proxy_url, allow_other_host: true
        end

        private

        def set_x_accel_redirect_header(redirect_url)
          response.headers["X-Accel-Redirect"] = redirect_url
        end

        def check_signature
          head :not_found unless signature_parameter_valid?
        end
      end
    end
  end
end
