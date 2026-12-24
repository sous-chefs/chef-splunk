# frozen_string_literal: true

control 'splunk-upgrade-server' do
  title 'Verify Splunk Enterprise upgraded to 10.0.5'
  only_if { os.linux? }

  describe file('/opt/splunk/bin/splunk') do
    it { should be_file }
  end

  describe package('splunk') do
    it { should be_installed }
    its('version') { should match(/\A10\.0\.5(?:-|$)/) }
  end

  describe service('Splunkd') do
    it { should be_installed }
    it { should be_enabled }
    it { should be_running }
  end
end
