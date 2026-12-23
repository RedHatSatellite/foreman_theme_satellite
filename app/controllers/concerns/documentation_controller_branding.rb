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

  def support_url
    'https://access.redhat.com/products/red-hat-satellite#get-support' # This is not included in RHOKP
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
end
