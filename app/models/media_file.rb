class MediaFile < ApplicationRecord
  has_many :storage_requests

  validates :file_size,
    presence: true,
    numericality: { only_integer: true, greater_than: 0 }

  validates :sha512, presence: true, uniqueness: true
  validates :content_type, presence: true, inclusion: Mime::LOOKUP.keys
  validates :width, numericality: { only_integer: true, greater_than: 0, allow_nil: true }
  validates :height, numericality: { only_integer: true, greater_than: 0, allow_nil: true }

  def self.s3_object(id)
    Aws::S3::Object.new(ENV["S3_BUCKET"], id.to_s, force_path_style: ENV["S3_FORCE_PATH_STYLE"].present?)
  end

  def s3_object
    self.class.s3_object(id)
  end

  def sha512_rfc9530
    "sha-512:#{Base64.urlsafe_encode64([ sha512 ].pack("H*"))}:"
  end
end
