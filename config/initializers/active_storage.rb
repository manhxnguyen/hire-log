# Active Storage walks its own associations when it reads and deletes files, which
# `strict_loading_by_default` would forbid.
ActiveSupport.on_load(:active_storage_record) { self.strict_loading_by_default = false }
