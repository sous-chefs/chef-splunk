# frozen_string_literal: true

require 'spec_helper'

describe 'splunk_server' do
  step_into :splunk_server
  platform 'ubuntu', '24.04'

  context 'action :install with defaults' do
    recipe do
      splunk_server 'default' do
        url 'https://download.splunk.com/products/splunk/releases/10.0.5/linux/splunk-10.0.5-3d2e2618f448-linux-amd64.deb'
        splunk_auth 'admin:notarealpassword'
      end
    end

    it { is_expected.to run_splunk_installer('splunk') }
    it { is_expected.to create_splunk_auth('admin').with(admin_password: 'notarealpassword') }
    it { is_expected.to start_splunk_service('splunk').with(admin_password: 'notarealpassword') }
    it { is_expected.to run_execute('update-splunk-mgmt-port').with(environment: { 'SPLUNK_USER' => 'admin', 'SPLUNK_PASSWORD' => 'notarealpassword' }) }
    it { is_expected.to run_ruby_block('update-splunk-receiver-port') }
    it { is_expected.to create_file('/opt/splunk/etc/system/local/inputs.conf').with(owner: 'splunk', group: 'splunk', mode: '600') }
  end

  context 'action :install with custom ports' do
    recipe do
      splunk_server 'custom' do
        url 'https://download.splunk.com/products/splunk/releases/10.0.5/linux/splunk-10.0.5-3d2e2618f448-linux-amd64.deb'
        mgmt_port 9089
        receiver_port 19997
        splunk_auth 'admin:notarealpassword'
      end
    end

    it { is_expected.to run_splunk_installer('splunk') }
    it { is_expected.to create_splunk_auth('admin').with(admin_password: 'notarealpassword') }
    it { is_expected.to start_splunk_service('splunk').with(admin_password: 'notarealpassword') }
    it { is_expected.to run_execute('update-splunk-mgmt-port').with(environment: { 'SPLUNK_USER' => 'admin', 'SPLUNK_PASSWORD' => 'notarealpassword' }) }
    it { is_expected.to run_ruby_block('update-splunk-receiver-port') }
    it { is_expected.to create_file('/opt/splunk/etc/system/local/inputs.conf').with(owner: 'splunk', group: 'splunk', mode: '600') }
  end

  context 'action :install with optimistic file locking' do
    recipe do
      splunk_server 'default' do
        url 'https://download.splunk.com/products/splunk/releases/10.0.5/linux/splunk-10.0.5-3d2e2618f448-linux-amd64.deb'
        splunk_auth 'admin:notarealpassword'
        optimistic_file_locking true
      end
    end

    it { is_expected.to start_splunk_service('splunk').with(optimistic_file_locking: true) }
  end

  context 'when Splunk can read its effective settings at startup' do
    let(:settings) { "mgmtHostPort = 127.0.0.1:8089\n" }
    let(:status) { 0 }

    before do
      allow(File).to receive(:executable?).and_call_original
      allow(File).to receive(:executable?).with('/opt/splunk/bin/splunk').and_return(true)
      allow_any_instance_of(Chef::Provider).to receive(:shell_out).and_call_original
      allow_any_instance_of(Chef::Provider).to receive(:shell_out)
        .with('/opt/splunk/bin/splunk', 'btool', 'web', 'list', 'settings', user: 'splunk')
        .and_return(double(exitstatus: status, stdout: settings))
    end

    recipe do
      splunk_server 'default' do
        url 'https://example.org/splunk.deb'
        splunk_auth 'admin:notarealpassword'
      end
    end

    it { is_expected.not_to run_execute('update-splunk-mgmt-port') }
    it { is_expected.to run_ruby_block('update-splunk-receiver-port') }

    context 'with a different port' do
      let(:settings) { "mgmtHostPort = localhost:18089\n" }

      it { is_expected.to run_execute('update-splunk-mgmt-port') }
    end

    context 'with a failed configuration probe' do
      let(:status) { 1 }

      it { is_expected.to run_execute('update-splunk-mgmt-port') }
    end
  end

  context 'action :remove' do
    recipe do
      splunk_server 'default' do
        url 'https://download.splunk.com/products/splunk/releases/10.0.5/linux/splunk-10.0.5-3d2e2618f448-linux-amd64.deb'
        splunk_auth 'admin:notarealpassword'
        action :remove
      end
    end

    it { is_expected.to remove_splunk_installer('splunk') }
  end
end
