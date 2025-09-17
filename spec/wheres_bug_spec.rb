# frozen_string_literal: true

RSpec.describe WheresBug do
  it "has a version number" do
    expect(WheresBug::VERSION).not_to be nil
  end

  describe "CLI" do
    it "has a CLI class" do
      expect(WheresBug::CLI).to be_a Class
    end
  end

  describe "Seeker" do 
    it "has a Seeker class" do
      expect(WheresBug::Seeker).to be_a Class
    end
    
    it "can be instantiated" do
      # Skip Rails loading for unit tests
      allow(File).to receive(:expand_path).and_return('/fake/path')
      allow_any_instance_of(WheresBug::Seeker).to receive(:require)
      allow(TTY::Prompt).to receive(:new).and_return(double('prompt'))
      
      expect { WheresBug::Seeker.new }.not_to raise_error
    end
  end

  describe "Routes" do
    it "has a Routes class" do
      expect(WheresBug::Routes).to be_a Class
    end
  end
end
