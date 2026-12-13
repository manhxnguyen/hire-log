# Views add crumbs with `add_breadcrumb(label, path)`; the layout renders them.
# The last crumb is the current page and is rendered without a link.
module BreadcrumbHelper
  Crumb = Data.define(:label, :path)

  def add_breadcrumb(label, path = nil)
    breadcrumbs << Crumb.new(label:, path:)
  end

  def breadcrumbs
    @breadcrumbs ||= []
  end
end
