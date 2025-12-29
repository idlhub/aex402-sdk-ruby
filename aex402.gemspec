# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name          = 'aex402'
  spec.version       = '0.1.0'
  spec.authors       = ['Aldrin']
  spec.email         = ['dev@aldrin.com']

  spec.summary       = 'Ruby SDK for AeX402 Hybrid StableSwap AMM on Solana'
  spec.description   = 'Client library for interacting with the AeX402 AMM program on Solana. ' \
                       'Supports 2-token and N-token pools, farming, lottery, TWAP oracle, and more.'
  spec.homepage      = 'https://github.com/aldrin/aex402-ruby'
  spec.license       = 'MIT'
  spec.required_ruby_version = '>= 2.7.0'

  spec.files         = Dir['lib/**/*.rb', 'README.md', 'LICENSE']
  spec.require_paths = ['lib']

  # Runtime dependencies
  spec.add_dependency 'base58', '~> 0.2'
  spec.add_dependency 'ed25519', '~> 1.3'

  # Development dependencies
  spec.add_development_dependency 'bundler', '~> 2.0'
  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'rspec', '~> 3.12'
  spec.add_development_dependency 'rubocop', '~> 1.50'
end
