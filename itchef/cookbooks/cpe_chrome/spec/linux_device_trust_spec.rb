# @lint-ignore FBCHEFCBLICENSE:OssConflict
# Copyright (c) 2026-present, Meta Platforms, Inc. and affiliates.
# All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require 'fbspec_cpe'

gate = 'enable chrome device trust key management'
helper_path = '/opt/google/chrome/chrome-management-service'
enrollment_dir = '/etc/opt/chrome/policies/enrollment'
key_path = "#{enrollment_dir}/DeviceTrustSigningKey"

recipe 'cpe_chrome::default', :supported => [:fedora40] do |tc|
  let(:chef_run) do
    run_chef_node(
      tc, CPEPlatform::FEDORA40, ChefRunMode::NORMAL, :error, ['cpe_chrome']
    ).converge(described_recipe) do |node|
      node.default['cpe_chrome']['manage_device_trust'] = manage_device_trust
      node.default['cpe_chrome']['profile'][
        'CloudManagementEnrollmentToken'] = 'test-token'
    end
  end

  before do
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:exist?).with(helper_path).and_return(true)
    allow(Dir).to receive(:exist?).and_call_original
    allow(Dir).to receive(:exist?).with(enrollment_dir).and_return(true)
  end

  context 'with device trust management enabled' do
    let(:manage_device_trust) { true }

    it 'sets the package post-install gate' do
      expect(chef_run).to edit_append_if_no_line(gate).with(
        :path => '/etc/default/google-chrome',
        :line => 'install_device_trust_key_management_command=true',
      )
    end

    it 'creates the chromemgmt group' do
      expect(chef_run).to create_group('chromemgmt')
    end

    it 'makes the management helper setgid chromemgmt' do
      expect(chef_run).to create_file(helper_path).with(
        :owner => 'root',
        :group => 'chromemgmt',
        :mode => '2755',
      )
    end

    it 'creates the signing key file with the mode Chrome expects' do
      expect(chef_run).to create_file(key_path).with(
        :owner => 'root',
        :group => 'chromemgmt',
        :mode => '0664',
      )
    end
  end

  context 'with device trust management disabled' do
    let(:manage_device_trust) { false }

    it 'manages no device trust state' do
      expect(chef_run).not_to edit_append_if_no_line(gate)
      expect(chef_run).not_to create_group('chromemgmt')
      expect(chef_run).not_to create_file(helper_path)
      expect(chef_run).not_to create_file(key_path)
    end
  end
end
