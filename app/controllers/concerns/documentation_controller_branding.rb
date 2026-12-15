require_relative '../../../lib/foreman_theme_satellite/documentation'

module DocumentationControllerBranding
  extend ActiveSupport::Concern

  # Keep the detailed mappings below for future restoration. All public
  # documentation redirects currently land on the configured version's index.
  def external_url(type:, options: {})
    documentation_redirect = %w[manual docs plugin_manual wiki].include?(type.to_s)
    upgrade_documentation_redirect = type.to_s == 'upgrade' && options[:section] == 'documentation'

    if documentation_redirect || upgrade_documentation_redirect
      documentation_root_url
    else
      super
    end
  end

  def documentation_url(section = nil, options = {})
    url = ''
    unless section.nil?
      dictionary = ForemanThemeSatellite::Documentation::USER_GUIDE_DICTIONARY
      matched_key = dictionary.keys.sort_by(&:length).reverse.find {|key| section.include? key}
      url = "#{documentation_root}/#{dictionary[matched_key]}" if matched_key
    end
    if url.empty?
      upstream_url = super(section, options)
      url = if (upstream_url =~ /redhat.com/)
              redirect_root_url(upstream_url)
            else
              documentation_root_url
            end
    end
    url
  end

  def plugin_documentation_url
    branded_url = ForemanThemeSatellite::Documentation::PLUGINS_DOCUMENTATION[plugin_documentation_params[:name]]
    branded_url ? "#{documentation_root}/#{branded_url}" : super
  end

  def wiki_url(section: '')
    documentation_url(section)
  end

  def support_url
    'https://access.redhat.com/products/red-hat-satellite#get-support' # This is not included in RHOKP
  end

  # For new documentation at docs.theforeman.org
  # We do not use flavor downstream, but keeping it here for the same method signature
  # rubocop:disable Lint/UnusedMethodArgument
  def docs_url(guide:, flavor:, chapter: nil)
    url = ForemanThemeSatellite::Documentation::DOCS_GUIDES_LINKS.dig(guide, chapter)
    url ? "#{documentation_root}/#{url}" : "#{documentation_root}/#{guide.downcase}/#{chapter}"
  end

  def upgrade_url(section)
    case section
    when 'documentation'
      "#{unversioned_documentation_root}#Upgrade"
    when 'helper'
      'https://access.redhat.com/labs/satelliteupgradehelper' # This is not included in RHOKP
    end
  end

  def documentation_root_url
    "#{unversioned_documentation_root}/#{ForemanThemeSatellite.documentation_version}"
  end

  alias_method :documentation_root, :documentation_root_url

  def unversioned_documentation_root
    "#{Setting[:satellite_documentation_url]}/en/documentation/red_hat_satellite"
  end

  private

  # Foreman rejects redirects to hosts outside trusted_redirect_domains.
  # The documentation server is an admin setting, including an offline portal.
  def allowed_redirect?(url)
    return true if configured_documentation_host?(url)

    super
  end

  def configured_documentation_host?(url)
    destination = URI.parse(url.to_s)
    configured = URI.parse(Setting[:satellite_documentation_url].to_s)
    return false unless destination.host && configured.host
    return false unless %w[http https].include?(destination.scheme)
    return false unless %w[http https].include?(configured.scheme)

    destination.host.casecmp(configured.host).zero?
  rescue URI::InvalidURIError, TypeError
    false
  end

  def redirect_root_url(upstream_url)
    docs_url_setting = Foreman.settings.find(:satellite_documentation_url)
    return upstream_url if docs_url_setting.value == docs_url_setting.default

    upstream_uri = URI.parse(upstream_url)
    default_host = URI.parse(docs_url_setting.default).host
    return upstream_url unless upstream_uri.host == default_host

    downstream_uri = URI.parse(Setting[:satellite_documentation_url])
    downstream_uri.path += upstream_uri.path
    downstream_uri.to_s
  end
  # rubocop:enable Lint/UnusedMethodArgument
end
