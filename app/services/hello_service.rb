class HelloService
  def greet
    {
      message: "Hello World",
      service: "Document Search Service v1",
      status: "operational",
      timestamp: Time.current.iso8601
    }
  end
end
