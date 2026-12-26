$: << File.dirname(__FILE__)
$: << File.join(File.dirname(__FILE__), "lib")

require 'alfred_feedback'
include AlfredFeedback
require 'cfpropertylist'
require 'erb'

global_dict_dir = '/System/Library/Assets{,V2}/com_apple_MobileAsset_DictionaryServices_dictionary*'
local_dict_dir = File.expand_path('~/Library/Dictionaries')

query = ARGV.join(" ")

def read_plist(file)
  CFPropertyList::List.new(:file => file).value.value
rescue StandardError
  {}
end

def get_dictionaries(dir)
  result = []
  Dir::glob(dir + "/*.dictionary/Contents/Info.plist").each do |file|
    data = []
    read_plist(file).each do |h|
      if h[0] == "CFBundleIdentifier"
        data[0] = h[1].value
      elsif h[0] == "CFBundleDisplayName"
        data[1] = h[1].value
      elsif h[0] == "CFBundleName"
        data[1] ||= h[1].value
        data[2] = h[1].value
      end
    end
    result << data
  end
  Dir::glob(dir + "/*.asset/Info.plist").each do |file|
    data = []
    read_plist(file).each do |dict|
      if dict[0] == "MobileAssetProperties"
        dict[1].value.each do |h|
          if h[0] == "DictionaryIdentifier"
            data[0] = h[1].value
          elsif h[0] == "DictionaryPackageDisplayName"
            data[1] = h[1].value
          elsif h[0] == "Language"
            data[2] = h[1].value
          end
        end
      end
    end
    result << data
  end
  return result
end

feedback = Feedback.new

dictionaries = get_dictionaries(global_dict_dir) + get_dictionaries(local_dict_dir)
dictionaries = dictionaries.select { |identifier, | identifier.to_s =~ /\A[\w.\-]+\z/ }
dictionaries.uniq(&:first).each do |identifier, name, category|
  arg = ERB::Util.url_encode(query) + ":" + identifier.to_s
  name = name.to_s
  category = category.to_s
  if name.index category
    display = name
  elsif name == ""
    display = category
  else
    display = "#{name} (#{category})"
  end
  feedback.add_item(display, :arg => arg, :icon => "icon.png")
end

puts feedback.to_xml
