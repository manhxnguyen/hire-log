module EnumHelper
  # Translated label for an enum value, e.g. enum_label(Contact, :role, 'hr') → "HR".
  def enum_label(model, attribute, value)
    return if value.blank?

    t("enums.#{model.model_name.i18n_key}.#{attribute}.#{value}")
  end

  # [label, value] pairs for a select.
  def enum_options(model, attribute)
    model.public_send(attribute.to_s.pluralize).keys.map { [ enum_label(model, attribute, it), it ] }
  end
end
