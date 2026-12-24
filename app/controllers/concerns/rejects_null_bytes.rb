# PostgreSQL can't store the character with code 0, and no browser sends it by itself. Requests that
# contain it get "400 Bad Request" here instead of an error somewhere further on.
module RejectsNullBytes
  extend ActiveSupport::Concern

  included do
    before_action :reject_null_bytes
  end

  private

  def reject_null_bytes
    raise ActionController::BadRequest, 'null byte in params' if null_byte?(request.parameters)
  end

  def null_byte?(value)
    case value
    when String then value.include?("\0")
    when Array then value.any? { null_byte?(it) }
    when Hash then value.any? { |key, item| null_byte?(key) || null_byte?(item) }
    else false
    end
  end
end
