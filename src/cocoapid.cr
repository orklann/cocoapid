@[Link(ldflags: "-framework Cocoa -framework Foundation #{__DIR__}/../ext/cocoapid.m")]
lib Native
  fun running_pids_app_path(app_path : LibC::Char*, out_count : LibC::SizeT*) : LibC::PidT*
  fun running_pids_free(pids : LibC::PidT*)
end

module CocoaPID
  class CocoaPID
    def running_pids(app_path : String) : Array(Int32)
      count = LibC::SizeT.new(0)
      ptr = AppPids.running_pids_app_path(app_path.to_unsafe, pointerof(count))
      return [] of Int32 if ptr.null? || count == 0

      begin
        Array(Int32).new(count.to_i) { |i| ptr[i].to_i32 }
      ensure
        AppPids.running_pids_free(ptr)
      end
    end
  end
end
