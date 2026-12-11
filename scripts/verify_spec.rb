require "open3"
require "yaml"

# Run inside the PR checkout with the base and head commit IDs from GitHub.
base, head = ARGV
abort "usage: ruby verify_spec.rb BASE_SHA HEAD_SHA" unless ARGV.size == 2 &&
  ARGV.all? { |sha| sha.match?(/\A[0-9a-f]{40}\z/) }

def git(*args)
  out, status = Open3.capture2("git", *args)
  abort "git command failed" unless status.success?
  out
end

path = ".github/ISSUE_TEMPLATE/spec.md"
changes = git("diff", "--no-renames", "--name-status", "#{base}...#{head}")
abort "expected exactly one template addition" unless changes == "A\t#{path}\n"
template = git("show", "#{head}:#{path}").force_encoding("UTF-8")
parts = template.match(/\A---\n(.+?)\n---\n(.*)\z/m)
abort "missing front matter" unless parts
meta = YAML.safe_load(parts[1])
abort "incorrect template metadata" unless meta.is_a?(Hash) &&
  meta["name"] == "仕様（Codex向け）" && meta["labels"] == "spec"

lines = parts[2].lines.map(&:chomp)
headings = %w[目的 対象リポジトリ・ファイル やること 完了条件 触らない場所 変更ファイル数の上限 人間の確認が必要な点]
actual = lines.grep(/^## /)
abort "incorrect headings or order" unless actual == headings.map { |title| "## #{title}" }
actual.each do |heading|
  guide = lines[lines.index(heading) + 1].to_s
  abort "missing guide for #{heading}" unless guide.match?(/\A<!-- (?:(?!-->).)*\S -->\z/)
end
puts "PASS issue #3: five acceptance criteria; base=#{base} head=#{head}"
