RSpec.describe BreadcrumbHelper do
  describe '#add_breadcrumb' do
    it 'collects crumbs in order' do
      helper.add_breadcrumb('Companies', '/companies')
      helper.add_breadcrumb('Acme')

      expect(helper.breadcrumbs.map(&:label)).to eq(%w[Companies Acme])
      expect(helper.breadcrumbs.map(&:path)).to eq([ '/companies', nil ])
    end
  end

  describe '#breadcrumbs' do
    it 'is empty when no crumb was added' do
      expect(helper.breadcrumbs).to eq([])
    end
  end
end
