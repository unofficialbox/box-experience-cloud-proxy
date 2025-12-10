@RestResource(urlMapping='/content/*')
global with sharing class BoxFileDownloadResource {
    public static final String AUTHORIZATION_HEADER = 'Authorization';
    public static final String APPLICATION_JSON_HEADER = 'application/json';
    public static final String APPLICATION_OCTET_STREAM_HEADER = 'application/octet-stream';
    public static final String CONTENT_DISPOSITION_HEADER = 'Content-Disposition';
    public static final String HTTP_METHOD = 'GET';
    public static final String CONTENT_TYPE_HEADER = 'Content-Type';
    public static final String ACCESS_TOKEN_PARAM = 'access_token';
    public static final String DOWNLOAD_URL_PARAM = 'download_url';
    public static final String FILENAME_PARAM = 'fileName';
    public static final String DOWNLOAD_PREFIX = 'https://dl.boxcloud.com';

    @HttpGet()
    global static void handleGetRequest(){
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;

        try {            
            String downloadURL = DOWNLOAD_PREFIX + request.params.get(DOWNLOAD_URL_PARAM);
            String fileName = request.params.get(FILENAME_PARAM);

            // Construct the download request and content
            HttpRequest httpRequest = new HttpRequest();
            httpRequest.setMethod(HTTP_METHOD);
            httpRequest.setEndpoint(downloadURL);
            httpRequest.setTimeout(60000);
            httpRequest.setHeader(AUTHORIZATION_HEADER, 'Bearer ' + request.params.get(ACCESS_TOKEN_PARAM));
            httpRequest.setHeader(CONTENT_TYPE_HEADER, APPLICATION_OCTET_STREAM_HEADER);
    
            Http http = new Http();
            HttpResponse httpResponse = http.send(httpRequest);
            System.debug('Download - Found status code: ' + httpResponse.getStatusCode());

            String contentDisposition = String.format(
                'attachment; filename="{0}"',
                new List<String>{
                    fileName
                });
            response.addHeader(CONTENT_DISPOSITION_HEADER, contentDisposition);
            response.addHeader(CONTENT_TYPE_HEADER, APPLICATION_OCTET_STREAM_HEADER);
            response.statusCode = 200;
            response.responseBody = httpResponse.getBodyAsBlob();
        }
        catch (Exception e) {
            // Fallback to catch any other exceptions that may occur
            response.statusCode = 400;
        }
    }
}